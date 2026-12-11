# Xray VLESS + xtls-rprx-vision + REALITY endpoint on native TCP/443
# (shares host port 443 with Hysteria 2 on UDP/443).
# Uses the Cloudflare-proxied www.<domain> wildcard endpoint (TLS 1.3 + HTTP/2)
# as the REALITY camouflage target without hardcoding the domain.
locals {
  domain = get_env("DOMAIN_NAME")

  config = {
    enabled        = true
    cpu            = 200
    memory         = 256
    memory_max     = 512
    port           = 443
    target_host    = "www.${local.domain}"
    target_port    = 443
    server_names   = ["www.${local.domain}"]
    min_client_ver = "1.8.2"
    # Disabled because Cloudflare's compact ECDSA handshake (~2,029 bytes)
    # cannot fit REALITY's 3,309-byte ML-DSA-65 signature (needs >3,500 bytes).
    enable_mldsa65 = false
  }
}
