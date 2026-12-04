include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

terraform {
  source = "../../../modules/cloudflare"
}

generate "cluster_providers" {
  path      = "providers_cluster.tf"
  if_exists = "overwrite_terragrunt"
  contents = join("\n", [
    include.root.locals.cluster_http_headers_var,
    include.root.locals.cluster_providers.vault,
  ])
}

locals {
  # Explicit rollout latches. Keep the issued workload token under Terraform
  # ownership, and publish the shared direct VPN origin A record (sync) for
  # native port 443 Hysteria 2 (UDP) and Xray (TCP).
  hysteria_acme_token_enabled = true
  vpn_dns_enabled             = true
}

dependency "infisical" {
  config_path = "../infisical"
}

inputs = {
  domain_name           = get_env("DOMAIN_NAME")
  cloudflare_account_id = get_env("CF_ACCOUNT_ID")
  cloudflare_api_token  = get_env("CF_API_TOKEN")
  porkbun_api_key       = get_env("PB_API_KEY")
  porkbun_secret_key    = get_env("PB_SECRET_KEY")
  owner_emails          = ["add4che@gmail.com"]
  access_team_name      = "run4w4y"

  infisical_host       = get_env("INFISICAL_HOST", "https://app.infisical.com")
  infisical_project_id = get_env("INFISICAL_PROJECT_ID")
  infisical_env_slug   = get_env("INFISICAL_ENV", "prod")
  ci_secret_targets    = dependency.infisical.outputs.ci_secret_targets

  ingress_rules = [
    for name, settings in {
      nomad  = { port = 4646, server_name = "server.global.nomad" }
      vault  = { port = 8200, server_name = "vault.service.consul" }
      consul = { port = 8501, server_name = "server.dc1.consul" }
      } : {
      hostname = name
      service  = "https://172.26.64.1:${settings.port}"
      origin_request = {
        ca_pool            = "/local/cluster-ca.pem"
        origin_server_name = settings.server_name
      }
    }
  ]

  hysteria_acme_token_enabled = local.hysteria_acme_token_enabled
  ech_enabled                 = false

  dns_only_records = local.vpn_dns_enabled ? {
    sync = {
      type    = "A"
      content = get_env("SERVER_IP_ADDRESS", "")
      ttl     = 300
    }
  } : {}
}
