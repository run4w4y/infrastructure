[[- $profiles := var "profiles" . -]]
[[- $remoteBasePath := var "remote_base_path" . -]]
[[- $needsPostgres := false -]]
[[- $needsRustfs := false -]]
[[- $needsConsulSnapshot := false -]]
[[- $manifest := list -]]
[[- range $p := $profiles -]]
  [[- if gt (len $p.postgres_databases) 0 -]][[- $needsPostgres = true -]][[- end -]]
  [[- if gt (len $p.rustfs_buckets) 0 -]][[- $needsRustfs = true -]][[- end -]]
  [[- if $p.include_consul_snapshot -]][[- $needsConsulSnapshot = true -]][[- end -]]
  [[- $manifest = append $manifest (dict "name" $p.name "config" (printf "/secrets/profiles/%s.toml" $p.name) "remote" (printf "gdrive:%s/%s" $remoteBasePath $p.remote_subpath) "check_read_data_subset" $p.check_read_data_subset) -]]
[[- end -]]
job [[ var "job_name" . | quote ]] {
  datacenters = [[ var "datacenters" . | toJson ]]
  type        = "batch"

  periodic {
    crons            = [ [[ var "cron" . | quote ]] ]
    prohibit_overlap = true
    time_zone        = [[ var "time_zone" . | quote ]]
  }

  group "backup" {
    count = 1

    network {
      mode = "bridge"
[[- if $needsConsulSnapshot ]]

      dns {
        servers = [[ var "consul_dns_servers" . | toJson ]]
      }
[[- end ]]
    }

    ephemeral_disk {
      size = [[ var "ephemeral_disk_mb" . ]]
    }

    restart {
      attempts = 1
      interval = "30m"
      delay    = "30s"
      mode     = "fail"
    }

    reschedule {
      attempts  = 0
      unlimited = false
    }
[[- if or $needsRustfs $needsPostgres ]]

    service {
      name = "backup"

      connect {
        sidecar_service {
          proxy {
[[- if $needsRustfs ]]
            upstreams {
              destination_name = "rustfs-api"
              local_bind_port  = 9000
            }
[[- end ]]
[[- if $needsPostgres ]]
            upstreams {
              destination_name = "postgres"
              local_bind_port  = 5432
            }
[[- end ]]
          }
        }

        sidecar_task {
          resources {
            cpu        = [[ var "sidecar_cpu" . ]]
            memory     = [[ var "sidecar_memory" . ]]
            memory_max = [[ var "sidecar_memory_max" . ]]
          }
        }
      }
    }
[[- end ]]

    task "backup" {
      leader = true
      driver = "docker"
      user   = "65534"

      vault {
        change_mode = "noop"
      }
[[- if $needsConsulSnapshot ]]

      identity {
        name        = "consul_backup"
        aud         = ["consul.io"]
        ttl         = "1h"
        file        = true
        change_mode = "noop"
      }
[[- end ]]

      config {
        [[ template "docker_image_config" . ]]
        force_pull      = false
        readonly_rootfs = true
        cap_drop        = ["ALL"]
        security_opt    = ["no-new-privileges"]
        pids_limit      = 128

        volumes = [
          "[[ var "cluster_ca_host_path" . ]]:/local/cluster-ca.pem:ro",
        ]

        mount {
          type     = "tmpfs"
          target   = "/tmp"
          readonly = false

          tmpfs_options {
            size = 67108864
          }
        }
      }

      env {
        TZ                       = "UTC"
        HOME                     = "/alloc/tmp"
        TMPDIR                   = "/alloc/tmp"
        RUSTIC_CACHE_DIR         = "/alloc/tmp/rustic-cache"
        RCLONE_CONFIG            = "/secrets/rclone.conf"
        BACKUP_PROFILES_MANIFEST = "/local/profiles.json"
        CLUSTER_CA_FILE          = "/local/cluster-ca.pem"
        CONSUL_HTTPS_ADDR        = "https://consul.service.consul:8501"
        CONSUL_AUTH_METHOD       = "nomad-workloads"
        CONSUL_JWT_FILE          = "/secrets/nomad_consul_backup.jwt"
        PG_ENV_FILE              = "/secrets/postgres.env"
      }

      template {
        destination = "local/profiles.json"
        change_mode = "noop"
        perms       = "0444"
        uid         = 65534
        gid         = 65534

        data = <<EOH
[[ $manifest | toJson ]]
EOH
      }

      template {
        destination = "secrets/rustic-password"
        change_mode = "noop"
        perms       = "0400"
        uid         = 65534
        gid         = 65534

        data = <<EOH
{{- with secret "secret/data/backup/config" -}}{{- .Data.data.rustic_password -}}{{- end -}}
EOH
      }

      template {
        destination = "secrets/rclone.conf"
        change_mode = "noop"
        perms       = "0400"
        uid         = 65534
        gid         = 65534

        data = <<EOH
[gdrive]
type = drive
scope = drive
{{- with secret "secret/data/backup/config" }}
client_id = {{ .Data.data.gdrive_client_id }}
client_secret = {{ .Data.data.gdrive_client_secret }}
token = {{ .Data.data.gdrive_token }}
{{- end }}
use_trash = false
EOH
      }
[[- if $needsPostgres ]]

      template {
        destination = "secrets/postgres.env"
        change_mode = "noop"
        perms       = "0400"
        uid         = 65534
        gid         = 65534

        data = <<EOH
PGHOST=127.0.0.1
PGPORT=5432
{{- with secret "secret/data/backup/postgres" }}
PGUSER='{{ .Data.data.username }}'
PGPASSWORD='{{ .Data.data.password }}'
{{- end }}
EOH
      }
[[- end ]]
[[- range $p := $profiles ]]

      template {
        destination = "secrets/profiles/[[ $p.name ]].toml"
        change_mode = "noop"
        perms       = "0400"
        uid         = 65534
        gid         = 65534

        data = <<EOH
[global]
no-progress = true

[repository]
repository = "rclone:gdrive:[[ $remoteBasePath ]]/[[ $p.remote_subpath ]]"
password-file = "/secrets/rustic-password"

[repository.options]
rclone-command = "rclone serve restic --addr localhost:0 --config /secrets/rclone.conf --tpslimit [[ var "rclone_tpslimit" $ ]] --drive-chunk-size [[ var "rclone_drive_chunk_size" $ ]]"

[init]
set-compression = [[ $p.compression ]]
set-datapack-size = "[[ $p.datapack_size ]]"
set-treepack-size = "[[ $p.treepack_size ]]"

[backup]
host = "[[ var "snapshot_host" $ ]]"

[forget]
group-by = "host,label,paths"
keep-daily = [[ $p.keep_daily ]]
keep-weekly = [[ $p.keep_weekly ]]
keep-monthly = [[ $p.keep_monthly ]]
prune = true
[[- if $p.include_consul_snapshot ]]

[[ "[[backup.snapshots]]" ]]
name = "consul-snapshot"
sources = ["-"]
label = "consul-snapshot"
tags = ["consul", "vault"]
force = true
stdin-filename = "consul/snapshot.snap"
stdin-command = "/usr/local/bin/backup-source consul-snapshot"
[[- end ]]
[[- range $db := $p.postgres_databases ]]

[[ "[[backup.snapshots]]" ]]
name = "postgres-[[ $db ]]"
sources = ["-"]
label = "postgres-[[ $db ]]"
tags = ["postgres", "db:[[ $db ]]"]
force = true
stdin-filename = "postgres/[[ $db ]].dump"
stdin-command = "/usr/local/bin/backup-source postgres [[ $db ]]"
[[- end ]]
[[- if gt (len $p.rustfs_buckets) 0 ]]
{{- with secret "secret/data/backup/rustfs" }}
[[- range $bucket := $p.rustfs_buckets ]]

[[ "[[backup.snapshots]]" ]]
name = "rustfs-[[ $bucket ]]"
sources = ["opendal:s3"]
label = "rustfs-[[ $bucket ]]"
tags = ["rustfs", "bucket:[[ $bucket ]]"]
as-path = "/rustfs/[[ $bucket ]]"

[backup.snapshots.options]
endpoint = {{ .Data.data.endpoint | toJSON }}
bucket = "[[ $bucket ]]"
region = {{ .Data.data.region | toJSON }}
access_key_id = {{ .Data.data.access_key | toJSON }}
secret_access_key = {{ .Data.data.secret_key | toJSON }}
enable_virtual_host_style = "false"
disable_config_load = "true"
disable_ec2_metadata = "true"
[[- end ]]
{{- end }}
[[- end ]]
EOH
      }
[[- end ]]

      resources {
        cpu        = [[ var "cpu" . ]]
        memory     = [[ var "memory" . ]]
        memory_max = [[ var "memory_max" . ]]
      }

      kill_timeout = "60s"

      logs {
        max_files     = 5
        max_file_size = 10
      }
    }
  }
}
