[[- $hostnames := var "hostnames" . -]]
[[- if eq (len $hostnames) 0 -]]
[[- $primaryDomain := var "primary_domain" . -]]
[[- if eq $primaryDomain "" -]]
[[- fail "either hostnames or primary_domain must be set" -]]
[[- end -]]
[[- $hostnames = list (printf "%s.%s" (var "subdomain" .) $primaryDomain) -]]
[[- end -]]
[[- $hostRules := list -]]
[[- range $h := $hostnames -]]
[[- $hostRules = append $hostRules (printf "Host(`%s`)" $h) -]]
[[- end -]]
[[- $hostRule := join " || " $hostRules -]]
job [[ var "job_name" . | quote ]] {
  datacenters = [[ var "datacenters" . | toJson ]]
  type        = "service"

  meta {
    role            = "native-paseo-relay"
    source_revision = [[ var "source_revision" . | quote ]]
  }

  group "relay" {
    count = 1

    network {
      mode = "bridge"
    }

    task "relay" {
      driver = "docker"
      user   = "65534"

      config {
        [[ template "docker_image_config" . ]]
        force_pull      = false
        init            = true
        readonly_rootfs = true
        cap_drop        = ["ALL"]
        security_opt    = ["no-new-privileges"]
        pids_limit      = 128

        mount {
          type   = "tmpfs"
          target = "/tmp"

          tmpfs_options {
            size = 16777216
          }
        }
      }

      env {
        PASEO_RELAY_ACCEPTORS               = "4"
        PASEO_RELAY_CONNECTIONS_PER_ACCEPTOR = "32"
        PASEO_RELAY_INGRESS_BUDGET_BYTES    = "134217728"
        PASEO_RELAY_MEMORY_WATERMARK_BYTES  = "402653184"
      }

      resources {
        cpu        = 100
        memory     = 32
        memory_max = 512
      }

      restart {
        attempts = 5
        interval = "10m"
        delay    = "5s"
        mode     = "delay"
      }

      kill_timeout = "30s"

      logs {
        max_files     = 3
        max_file_size = 10
      }
    }

    service {
      name = "paseo-relay"
      task = "relay"
      port = "4000"

      tags = [
        "traefik.enable=true",
        "traefik.consulcatalog.connect=true",
        "traefik.subdomain=[[ var "subdomain" . ]]",
        "traefik.http.routers.paseo-relay.entrypoints=web",
        "traefik.http.routers.paseo-relay.rule=([[ $hostRule ]]) && (Path(`/ws`) || Path(`/health`) || Path(`/ready`))"
      ]

      check {
        name     = "paseo-relay-ready"
        type     = "http"
        path     = "/ready"
        expose   = true
        interval = "15s"
        timeout  = "5s"

        check_restart {
          limit = 3
          grace = "90s"
        }
      }

      connect {
        sidecar_service {
          proxy {
            local_service_address = "127.0.0.1"
            local_service_port    = 4000
          }
        }

        sidecar_task {
          resources {
            cpu        = 25
            memory     = 32
            memory_max = 128
          }
        }
      }
    }

    update {
      max_parallel      = 1
      min_healthy_time  = "10s"
      healthy_deadline  = "5m"
      progress_deadline = "8m"
      auto_revert       = true
    }
  }
}
