include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
  # Temporarily skip root.hcl's HCP cloud backend while app.terraform.io is down.
  # Remove merge_strategy, cluster_http_headers, and generate "backend" once HCP recovers.
  merge_strategy = "no_merge"
}

terraform {
  source = "../../../modules/buh"
}

# Temporary local backend override while HCP Terraform (app.terraform.io) is unavailable.
# Remove this block and run `terragrunt init -migrate-state` once HCP Terraform recovers.
generate "backend" {
  path      = "backend.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<-EOF
    terraform {
      backend "local" {
        path = "${get_terragrunt_dir()}/terraform.tfstate"
      }
    }
  EOF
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
  domain = get_env("DOMAIN_NAME")

  desktop_rules = <<-EOT
    use work-snx
    use private-lan
    use cluster-infra
    use ai-dev
    use media-social
    use games-pc

    @work-snx
    @private-lan
    @cluster-infra
    @ai-dev
    @media-social
    @games-pc

    * => direct
  EOT

  phone_rules = <<-EOT
    use private-lan
    use ru-direct
    use cn-direct

    @private-lan
    @ru-direct
    @cn-direct
    * => proxy
  EOT

  quest_rules = <<-EOT
    use private-lan

    @private-lan
    * => proxy
  EOT
}

inputs = {
  cluster_http_headers = include.root.locals.http_headers
  buh_endpoint         = "https://edge.${local.domain}"
  primary_domain       = local.domain
  extra_bundles_json   = get_env("BUH_EXTRA_BUNDLES_JSON")

  # The buh allocation owns these loopback Connect listeners; they are not
  # public VPN endpoints or dynamic Nomad host ports.
  node_overrides = {
    host1 = {
      code  = "us"
      label = "US"
      xray = {
        api_addr = "http://127.0.0.1:18085"
      }
      hysteria = {
        api_addr = "http://127.0.0.1:18087"
      }
    }
  }

  devices = {
    pc = {
      preset        = "desktop"
      client_format = "mihomo"
      rules_dsl     = local.desktop_rules
      note          = "Desktop PC"
    }

    laptop = {
      preset        = "desktop"
      client_format = "mihomo"
      rules_dsl     = local.desktop_rules
      note          = "Laptop"
    }

    phone = {
      preset        = "mobile"
      client_format = "mihomo"
      rules_dsl     = local.phone_rules
      note          = "Phone"
    }

    meta-quest = {
      preset        = "mobile"
      client_format = "mihomo"
      rules_dsl     = local.quest_rules
      note          = "Meta Quest"
    }
  }
}
