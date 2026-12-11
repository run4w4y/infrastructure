# policies for reading secrets

resource "vault_policy" "cloudflare_tunnel" {
  name   = "cloudflare_tunnel"
  policy = <<EOT
    path "${vault_kv_secret_v2.cloudflare_tunnel_secret.path}" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_policy" "rustfs" {
  name   = "rustfs"
  policy = <<EOT
    path "${vault_kv_secret_v2.rustfs_secret.path}" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_policy" "traefik" {
  name   = "traefik"
  policy = <<EOT
    path "${vault_kv_secret_v2.traefik_secret.path}" {
      capabilities = ["read"]
    }
  EOT
}
