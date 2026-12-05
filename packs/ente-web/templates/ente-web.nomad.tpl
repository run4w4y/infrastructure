[[- $primaryDomain := var "primary_domain" . -]]
[[- $apps := var "apps" . -]]
job [[ var "job_name" . | quote ]] {
  datacenters = [[ var "datacenters" . | toJson ]]
  type        = "service"

  group "ente-web" {
    count = [[ var "count" . ]]

    network {
      mode = "bridge"

      port "gateway" {
        to = 3005
      }
[[- range $app := $apps ]]

      port [[ $app.name | quote ]] {
        to = [[ $app.port ]]
      }
[[- end ]]
    }

    service {
      name = "ente-web"
      task = "ente-web-gateway"
      port = "3005"

      tags = [
        "traefik.enable=true",
        "traefik.consulcatalog.connect=true",
[[- range $app := $apps ]]
        "traefik.http.routers.ente-web-[[ $app.name ]].rule=Host(`[[ $app.subdomain ]].[[ $primaryDomain ]]`)",
        "traefik.http.routers.ente-web-[[ $app.name ]].entrypoints=web",
        "traefik.http.routers.ente-web-[[ $app.name ]].service=ente-web",
[[- end ]]
      ]

      check {
        name     = "ente-web-gateway-http"
        task     = "ente-web-gateway"
        type     = "http"
        port     = "gateway"
        path     = "/healthz"
        interval = "15s"
        timeout  = "3s"
        expose   = true
      }

      connect {
        sidecar_service {}
        sidecar_task {
          resources {
            cpu        = [[ var "sidecar_cpu" . ]]
            memory     = [[ var "sidecar_memory" . ]]
            memory_max = [[ var "sidecar_memory_max" . ]]
          }
        }
      }
    }

    task "ente-web-gateway" {
      driver = "docker"

      service {
        name = "ente-web-gateway-health"
        port = "gateway"
        tags = ["traefik.enable=false"]

        check {
          name     = "ente-web-gateway-liveness"
          type     = "http"
          path     = "/healthz"
          interval = "15s"
          timeout  = "3s"

          check_restart {
            limit = 3
            grace = "30s"
          }
        }
      }

      config {
        image   = [[ var "gateway_image" . | quote ]]
        command = "nginx"
        args    = ["-c", "/local/nginx.conf", "-g", "daemon off;"]
      }

      template {
        destination = "local/nginx.conf"
        change_mode = "restart"
        data        = <<EOH
worker_processes 1;
pid /tmp/nginx.pid;
error_log /dev/stderr warn;
events { worker_connections 512; }
http {
  access_log off;
  server_tokens off;
  keepalive_timeout 15s;
  client_body_temp_path /tmp/client_temp;
  proxy_temp_path /tmp/proxy_temp;
  proxy_http_version 1.1;
  proxy_set_header Connection "";
  proxy_set_header Host $http_host;
  proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
  proxy_set_header X-Forwarded-Proto $http_x_forwarded_proto;
  proxy_buffering off;

  server {
    listen 3005 default_server;
    server_name _;
    location = /healthz { return 200 "ok\n"; }
    location / { return 421; }
  }
[[- range $app := $apps ]]
  upstream [[ $app.name ]] {
    server 127.0.0.1:[[ $app.port ]];
    keepalive 2;
  }
  server {
    listen 3005;
    server_name [[ $app.subdomain ]].[[ $primaryDomain ]];
    location / { proxy_pass http://[[ $app.name ]]; }
  }
[[- end ]]
}
EOH
      }

      resources {
        cpu    = [[ var "gateway_cpu" . ]]
        memory = [[ var "gateway_memory" . ]]
      }
    }
[[- range $app := $apps ]]

    task "ente-web-[[ $app.name ]]" {
      driver = "docker"

      service {
        name = "ente-web-[[ $app.name ]]"
        port = [[ $app.name | quote ]]
        tags = ["traefik.enable=false"]

        check {
          name     = "ente-web-[[ $app.name ]]-http"
          type     = "http"
          path     = [[ $app.health_path | quote ]]
          interval = "15s"
          timeout  = "3s"

          check_restart {
            limit = 3
            grace = "30s"
          }
        }
      }

      config {
        [[ template "docker_image_config" $ ]]
        command = "/usr/local/bin/serve"
        args = [
          "/app/[[ $app.serve_dir ]]",
          "-l", "tcp://0.0.0.0:[[ $app.port ]]"
        ]
      }

      resources {
        cpu    = [[ var "cpu" $ ]]
        memory = [[ var "memory" $ ]]
      }
    }
[[- end ]]

    restart {
      attempts = 10
      interval = "5m"
      delay    = "25s"
      mode     = "delay"
    }
  }

  update {
    max_parallel     = 1
    min_healthy_time = "10s"
    healthy_deadline = "5m"
    auto_revert      = false
    canary           = 0
  }
}
