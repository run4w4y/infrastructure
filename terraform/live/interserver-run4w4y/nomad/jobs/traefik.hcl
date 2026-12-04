locals {
  config = {
    cpu    = 100
    memory = 128
    # The reservation is the hard limit while Nomad memory oversubscription is disabled.
    sidecar_memory = 256
    http_port      = 8080
    https_port     = 8088
    dashboard_port = 8989
    primary_domain = get_env("DOMAIN_NAME")
    count          = 1
  }
}
