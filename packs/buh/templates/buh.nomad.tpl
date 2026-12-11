[[- $primaryDomain := var "primary_domain" . -]]
[[- if eq $primaryDomain "" -]]
[[- fail "primary_domain must be set" -]]
[[- end -]]
[[- $publicHost := printf "%s.%s" (var "subdomain" .) $primaryDomain -]]
job [[ var "job_name" . | quote ]] {
  datacenters = [[ var "datacenters" . | toJson ]]
  type        = "service"

  meta {
    role            = "buh"
    source_revision = [[ var "source_revision" . | quote ]]
  }

  group "buh" {
    count = 1

    network {
      mode = "bridge"

      dns {
        servers = [[ var "consul_dns_servers" . | toJson ]]
      }
    }

    task "buh" {
      driver = "docker"
      user   = "65534"

      vault {
        env         = false
        change_mode = "noop"
      }

      # Default Nomad workload identity (/secrets/nomad_token) scoped by
      # nomad_acl_policy.buh_node_discovery for reading VPN nodes and allocations.
      identity {
        env  = false
        file = true
      }

      identity {
        name        = "consul_kv"
        aud         = ["consul.io"]
        ttl         = "1h"
        file        = true
        change_mode = "noop"
      }

      config {
        [[ template "docker_image_config" . ]]
        force_pull      = false
        init            = true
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
            size = 16777216
          }
        }
      }

      env {
        IP                               = "127.0.0.1"
        PORT                             = "8080"
        BUH_PUBLIC_BASE_URL              = "https://[[ $publicHost ]]"
        BUH_COOKIE_SECURE                = "true"
        CLUSTER_CA_FILE                  = "/local/cluster-ca.pem"
        VAULT_ADDR                       = "https://vault.service.consul:8200"
        BUH_VAULT__KV_MOUNT              = "secret"
        BUH_VAULT__KV_PATH               = "buh/config"
        BUH_VAULT__TRANSIT_MOUNT         = "transit"
        BUH_VAULT__TRANSIT_KEY           = "buh-devices"
        BUH_VAULT__USERPASS_MOUNT        = "buh-userpass"
        CONSUL_HTTPS_ADDR                = "https://consul.service.consul:8501"
        CONSUL_AUTH_METHOD               = "nomad-workloads"
        CONSUL_JWT_FILE                  = "/secrets/nomad_consul_kv.jwt"
        BUH_CONSUL__PREFIX               = "buh"
        NOMAD_ADDR                       = [[ var "nomad_addr" . | quote ]]
        NOMAD_NAMESPACE                  = [[ var "nomad_namespace" . | quote ]]
        BUH_NOMAD__ENABLED               = "true"
        BUH_NOMAD__TOKEN_FILE            = "/secrets/nomad_token"
        BUH_NOMAD__XRAY_JOB              = [[ var "nomad_xray_job" . | quote ]]
        BUH_NOMAD__HYSTERIA_JOB          = [[ var "nomad_hysteria_job" . | quote ]]
        BUH_NOMAD__REFRESH_SECS          = "20"
        BUH_XRAY__INBOUND_TAG            = "vless-reality"
        BUH_XRAY__RECONCILE_SECS         = "20"
        BUH_HYSTERIA__AUTH_ON_MAIN_LISTENER = "true"
        RUST_LOG                         = "buh=info,service=info,nodes_nomad=info,edge_xray=info,edge_hysteria=info,tower_http=warn"
      }

      resources {
        cpu        = [[ var "cpu" . ]]
        memory     = [[ var "memory" . ]]
        memory_max = [[ var "memory_max" . ]]
      }

      restart {
        attempts = 10
        interval = "5m"
        delay    = "15s"
        mode     = "delay"
      }

      kill_timeout = "30s"

      logs {
        max_files     = 3
        max_file_size = 10
      }
    }

    service {
      name = "buh"
      task = "buh"
      port = "8080"

      tags = [
        "traefik.enable=true",
        "traefik.consulcatalog.connect=true",
        "traefik.subdomain=[[ var "subdomain" . ]]",
        "traefik.http.routers.buh.entrypoints=web",
        "traefik.http.routers.buh.rule=Host(`[[ $publicHost ]]`) && !PathPrefix(`/internal/`) && !Path(`/health`) && !Path(`/ready`)",
        "traefik.http.routers.buh.observability.accesslogs=false",
      ]

      check {
        name     = "buh-ready"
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
            local_service_port    = 8080

            # Transparent proxy lets buh dial each discovered node's xray-api
            # and hysteria-api Connect sidecars directly over mTLS while cluster
            # control-plane APIs and public HTTPS catalog fetches bypass Envoy.
            # Nomad permits only one Connect sidecar per group with transparent_proxy,
            # so Hysteria auth callbacks share this sidecar via Consul L7 intentions
            # (allowing hysteria-api only POST /internal/hy2/auth/*).
            transparent_proxy {
              no_dns                 = true
              exclude_outbound_ports = [53, 443, 4646, 8200, 8501, 8600]
            }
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

    update {
      max_parallel      = 1
      min_healthy_time  = "10s"
      healthy_deadline  = "5m"
      progress_deadline = "8m"
      auto_revert       = true
    }
  }
}
