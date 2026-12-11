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

  # Apply bundle exceptions first, then proxy any remaining traffic.
  default_device_rules = <<-EOT
    use private-lan
    use cluster-infra
    use ai-dev
    use media-social

    @private-lan
    @cluster-infra
    @ai-dev
    @media-social

    * => proxy
  EOT
}

inputs = {
  cluster_http_headers = include.root.locals.http_headers
  buh_endpoint         = "https://edge.${local.domain}"
  primary_domain       = local.domain
  extra_bundles_json   = get_env("BUH_EXTRA_BUNDLES_JSON", "[]")

  # Customize display code/label on the Nomad-discovered edge node.
  # Hysteria stays disabled in rendered profiles until the hysteria Nomad job
  # cuts over to buh HTTP auth.
  node_overrides = {
    host1 = {
      code  = "us"
      label = "US"
      hysteria = {
        enabled = false
      }
    }
  }

  devices = {
    pc = {
      preset        = "desktop"
      client_format = "mihomo"
      rules_dsl     = local.default_device_rules
      note          = "Desktop PC"
    }

    laptop = {
      preset        = "desktop"
      client_format = "mihomo"
      rules_dsl     = local.default_device_rules
      note          = "Laptop"
    }

    phone = {
      preset        = "mobile"
      client_format = "mihomo"
      rules_dsl     = local.default_device_rules
      note          = "Phone"
    }

    meta-quest = {
      preset        = "mobile"
      client_format = "mihomo"
      rules_dsl     = local.default_device_rules
      note          = "Meta Quest"
    }
  }
}
