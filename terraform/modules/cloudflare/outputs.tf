output "zone_id" {
  description = "Cloudflare zone ID for the managed domain."
  value       = cloudflare_zone.this.id
}

output "zone_name" {
  description = "Cloudflare zone name."
  value       = cloudflare_zone.this.name
}

output "cloudflare_account_id" {
  description = "Cloudflare account ID that owns the managed zone."
  value       = var.cloudflare_account_id
}

output "nameservers" {
  description = "Authoritative name-servers you must set at Porkbun"
  value       = cloudflare_zone.this.name_servers
}

output "tunnel_id" {
  description = "UUID of the Cloudflare Zero-Trust tunnel"
  value       = cloudflare_zero_trust_tunnel_cloudflared.this_tunnel.id
}

output "tunnel_cname_target" {
  description = "Connector hostname (<uuid>.cfargotunnel.com)"
  value       = "${cloudflare_zero_trust_tunnel_cloudflared.this_tunnel.id}.cfargotunnel.com"
}

output "app_hostnames" {
  description = "Map of application hostnames → DNS record IDs"
  value = {
    for host, rec in cloudflare_dns_record.apps :
    host => rec.id
  }
}

output "pages_projects" {
  description = "Map of Cloudflare Pages project keys to project names and pages.dev subdomains"
  value = {
    for key, project in cloudflare_pages_project.this :
    key => {
      name      = project.name
      subdomain = project.subdomain
    }
  }
}

output "pages_domains" {
  description = "Map of Cloudflare Pages custom domains to Pages domain status and DNS record IDs"
  value = {
    for key, domain in cloudflare_pages_domain.this :
    key => {
      name          = domain.name
      project_name  = domain.project_name
      status        = domain.status
      dns_record_id = cloudflare_dns_record.pages_domains[key].id
    }
  }
}

output "dns_only_hostnames" {
  description = "Map of direct DNS hostnames to their Cloudflare record IDs."
  value = {
    for hostname, record in cloudflare_dns_record.dns_only :
    hostname => record.id
  }
}

output "hysteria_acme_token_id" {
  description = "ID of the Terraform-issued Cloudflare account token used for Hysteria ACME DNS-01 challenges."
  value       = try(cloudflare_account_token.hysteria_acme[0].id, null)
}
