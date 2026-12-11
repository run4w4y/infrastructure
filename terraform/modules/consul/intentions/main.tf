locals {
  service_intentions = {
    "chromium"          = ["operator-root"]
    "cloudflared"       = ["traefik", "operator-root"]
    "cv-registry"       = ["traefik", "operator-root"]
    "cv-registry-web"   = ["traefik", "operator-root"]
    "ente-museum"       = ["traefik", "operator-root"]
    "ente-web"          = ["traefik", "operator-root"]
    "ente-web-accounts" = ["traefik", "operator-root"]
    "ente-web-albums"   = ["traefik", "operator-root"]
    "ente-web-auth"     = ["traefik", "operator-root"]
    "ente-web-cast"     = ["traefik", "operator-root"]
    "ente-web-photos"   = ["traefik", "operator-root"]
    "minio-api"         = ["traefik", "ente-museum", "cv-registry", "operator-root", "backup"]
    "minio-console"     = ["operator-root"]
    "minio-dashboard"   = ["traefik", "operator-root"]
    "nats"              = ["operator-root"]
    "paseo-relay"       = ["traefik"]
    "xray-api"          = ["buh"]
    "hysteria-api"      = ["buh"]
    "postgres"          = ["ente-museum", "cv-registry", "operator-root", "backup"]
    "traefik" = [
      "cloudflared",
      "minio-api",
      "minio-dashboard",
      "ente-web-photos",
      "ente-web-accounts",
      "ente-web-auth",
      "ente-web-cast",
      "ente-web-albums",
      "operator-root",
    ]
    "traefik-dashboard" = ["operator-root"]
  }
}

resource "consul_config_entry" "service_intentions" {
  for_each = local.service_intentions

  kind = "service-intentions"
  name = each.key

  config_json = jsonencode({
    Sources = [
      for source in each.value : {
        Name       = source
        Action     = "allow"
        Precedence = 9
        Type       = "consul"
      }
    ]
  })
}

resource "consul_config_entry" "paseo_relay_defaults" {
  kind = "service-defaults"
  name = "paseo-relay"

  config_json = jsonencode({
    Protocol         = "http"
    Expose           = {}
    MeshGateway      = {}
    TransparentProxy = {}
  })
}

# L7 HTTP intention for buh: Traefik can reach all public console/subscription
# routes but is denied /internal/*, while hysteria-api sidecars on any Nomad
# client node can only POST to /internal/hy2/auth/*.
resource "consul_config_entry" "buh_service_intentions" {
  kind = "service-intentions"
  name = "buh"

  config_json = jsonencode({
    Sources = [
      {
        Name       = "traefik"
        Precedence = 9
        Type       = "consul"
        Permissions = [
          {
            Action = "deny"
            HTTP = {
              PathPrefix = "/internal/"
            }
          },
          {
            Action = "allow"
            HTTP = {
              PathPrefix = "/"
            }
          },
        ]
      },
      {
        Name       = "hysteria-api"
        Precedence = 9
        Type       = "consul"
        Permissions = [
          {
            Action = "allow"
            HTTP = {
              PathPrefix = "/internal/hy2/auth/"
              Methods    = ["POST"]
            }
          },
        ]
      },
    ]
  })
}

resource "consul_config_entry" "buh_defaults" {
  kind = "service-defaults"
  name = "buh"

  config_json = jsonencode({
    Protocol         = "http"
    Expose           = {}
    MeshGateway      = {}
    TransparentProxy = {}
  })
}

resource "consul_config_entry" "xray_api_defaults" {
  kind = "service-defaults"
  name = "xray-api"

  config_json = jsonencode({
    Protocol    = "grpc"
    Expose      = {}
    MeshGateway = {}
    TransparentProxy = {
      DialedDirectly = true
    }
  })
}

resource "consul_config_entry" "hysteria_api_defaults" {
  kind = "service-defaults"
  name = "hysteria-api"

  config_json = jsonencode({
    Protocol    = "http"
    Expose      = {}
    MeshGateway = {}
    TransparentProxy = {
      DialedDirectly = true
    }
  })
}
