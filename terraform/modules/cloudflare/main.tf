# creates a cloudflare zone
resource "cloudflare_zone" "this" {
  name                = var.domain_name
  type                = "full"
  vanity_name_servers = []

  account = {
    id = var.cloudflare_account_id
  }
}

resource "cloudflare_zone_setting" "ech" {
  zone_id    = cloudflare_zone.this.id
  setting_id = "ech"
  value      = var.ech_enabled ? "on" : "off"
}

# request nameservers change to the cloudflare ones
resource "porkbun_nameservers" "to_cloudflare" {
  domain      = var.domain_name
  nameservers = cloudflare_zone.this.name_servers
}

# create a cloudflare tunnel
resource "cloudflare_zero_trust_tunnel_cloudflared" "this_tunnel" {
  account_id    = var.cloudflare_account_id
  name          = var.tunnel_name
  tunnel_secret = jsondecode(data.vault_kv_secret_v2.cloudflared_tunnel_secret.data_json).secret
  config_src    = "cloudflare"
}

# configure ingress rules for the tunnel
resource "cloudflare_zero_trust_tunnel_cloudflared_config" "this_tunnel_cfg" {
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.this_tunnel.id
  source     = "cloudflare"

  config = {
    ingress = concat([
      for r in var.ingress_rules : {
        hostname = "${r.hostname}.${var.domain_name}"
        path     = "^/v1/agent/connect/ca/leaf(/|$)"
        service  = "http_status:403"
      } if r.hostname == "consul"
      ], [
      for r in var.ingress_rules : {
        hostname = "${r.hostname}.${var.domain_name}"
        path     = ""
        service  = r.service
        origin_request = r.origin_request == null ? null : merge(r.origin_request,
          contains(local.admin_services, r.hostname) ? {
            access = {
              required  = true
              team_name = var.access_team_name
              aud_tag   = [cloudflare_zero_trust_access_application.admin[r.hostname].aud]
            }
          } : {}
        )
      }
    ], [{ service = var.traefik_address, path = "" }])
  }
}

# proxy dns records for the specified subdomains
resource "cloudflare_dns_record" "apps" {
  for_each = {
    for r in var.ingress_rules : r.hostname => {
      host_fqdn = "${r.hostname}.${var.domain_name}"
    }
  }

  zone_id = cloudflare_zone.this.id
  name    = each.value.host_fqdn
  type    = "CNAME"
  ttl     = 1
  content = "${cloudflare_zero_trust_tunnel_cloudflared.this_tunnel.id}.cfargotunnel.com"
  proxied = true
}

# wildcard proxy dns record
resource "cloudflare_dns_record" "wildcard_record" {
  zone_id = cloudflare_zone.this.id
  name    = "*.${var.domain_name}"
  type    = "CNAME"
  ttl     = 1
  content = "${cloudflare_zero_trust_tunnel_cloudflared.this_tunnel.id}.cfargotunnel.com"
  proxied = true
}

resource "cloudflare_dns_record" "dns_only" {
  for_each = var.dns_only_records

  zone_id = cloudflare_zone.this.id
  name    = "${each.key}.${var.domain_name}"
  type    = upper(each.value.type)
  ttl     = each.value.ttl
  content = each.value.content
  proxied = false
}

data "cloudflare_account_api_token_permission_groups_list" "hysteria" {
  count = var.hysteria_acme_token_enabled ? 1 : 0

  account_id = var.cloudflare_account_id
}

locals {
  hysteria_zone_permission_groups = try({
    for permission in data.cloudflare_account_api_token_permission_groups_list.hysteria[0].result :
    permission.name => permission.id
    if contains(permission.scopes, "com.cloudflare.api.account.zone")
  }, {})
}

resource "cloudflare_account_token" "hysteria_acme" {
  count = var.hysteria_acme_token_enabled ? 1 : 0

  account_id = var.cloudflare_account_id
  name       = "hysteria-acme-${replace(var.domain_name, ".", "-")}"

  policies = [{
    effect = "allow"
    permission_groups = [
      { id = local.hysteria_zone_permission_groups["Zone Read"] },
      { id = local.hysteria_zone_permission_groups["DNS Write"] },
    ]
    resources = jsonencode({
      "com.cloudflare.api.account.zone.${cloudflare_zone.this.id}" = "*"
    })
  }]

  lifecycle {
    prevent_destroy = true

    precondition {
      condition = (
        contains(keys(local.hysteria_zone_permission_groups), "DNS Write") &&
        contains(keys(local.hysteria_zone_permission_groups), "Zone Read")
      )
      error_message = "The Cloudflare API token could not resolve the DNS Write and Zone Read permission groups."
    }
  }
}
