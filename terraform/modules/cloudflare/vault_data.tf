# read the tunnel secret from vault

data "vault_kv_secret_v2" "cloudflared_tunnel_secret" {
  mount = "secret"
  name  = "cloudflared/tunnel-secret"
}

# create the tunnel-id secret

resource "vault_kv_secret_v2" "cloudflared_tunnel_id" {
  mount = "secret"
  name  = "cloudflared/tunnel-id"
  data_json = jsonencode({
    tunnel_id = cloudflare_zero_trust_tunnel_cloudflared.this_tunnel.id
  })
}

resource "vault_kv_secret_v2" "hysteria_acme" {
  count = var.hysteria_acme_token_enabled ? 1 : 0

  mount = "secret"
  name  = "hysteria/acme"
  data_json = jsonencode({
    cloudflare_api_token = cloudflare_account_token.hysteria_acme[0].value
  })

  lifecycle {
    prevent_destroy = true
  }
}
