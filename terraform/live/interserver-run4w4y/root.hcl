locals {
  unit = path_relative_to_include()

  # Generic HTTP headers attached to administrative cluster API providers.
  # In this environment they carry Cloudflare Access service token credentials.
  http_headers = get_env("CF_ACCESS_CLIENT_ID", "") == "" ? {} : {
    "CF-Access-Client-Id"     = get_env("CF_ACCESS_CLIENT_ID")
    "CF-Access-Client-Secret" = get_env("CF_ACCESS_CLIENT_SECRET")
  }

  cluster_http_headers_var = <<-EOF
    variable "cluster_http_headers" {
      description = "Optional HTTP headers sent to cluster administrative APIs."
      type        = map(string)
      default     = {}
      sensitive   = true
    }
  EOF

  cluster_providers = {
    vault = <<-EOF
      provider "vault" {
        dynamic "headers" {
          for_each = var.cluster_http_headers

          content {
            name  = headers.key
            value = headers.value
          }
        }
      }
    EOF

    consul = <<-EOF
      provider "consul" {
        dynamic "header" {
          for_each = var.cluster_http_headers

          content {
            name  = header.key
            value = header.value
          }
        }
      }
    EOF

    nomad = <<-EOF
      provider "nomad" {
        dynamic "headers" {
          for_each = var.cluster_http_headers

          content {
            name  = headers.key
            value = headers.value
          }
        }
      }
    EOF
  }
}

inputs = {
  cluster_http_headers = local.http_headers
}

generate "backend" {
  path      = "backend.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<-EOF
    terraform {
      cloud {
        organization = "${get_env("TF_CLOUD_ORGANIZATION")}"

        workspaces {
          project = "${get_env("TF_CLOUD_PROJECT")}"
          name    = "interserver-run4w4y-${local.unit}"
        }
      }
    }
  EOF
}
