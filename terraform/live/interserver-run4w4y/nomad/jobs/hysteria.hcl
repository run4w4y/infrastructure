# Hysteria 2 VPN endpoint (Salamander obfuscation on native UDP/443,
# loopback HTTPS masquerade/health on 127.0.0.1:8443).
locals {
  config = {
    enabled     = true
    cpu         = 200
    memory      = 256
    memory_max  = 512
    port        = 443
    health_port = 8443
    hostname    = "sync.${get_env("DOMAIN_NAME")}"
    acme_email  = get_env("ACME_EMAIL", "")
    count       = 1
  }
}
