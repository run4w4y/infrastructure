terraform {
  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "~> 4.3"
    }

    buh = {
      source  = "registry.terraform.io/run4w4y/buh"
      version = "~> 0.1"
    }
  }
}

data "vault_kv_secret_v2" "buh_config" {
  mount = var.vault_kv_mount
  name  = var.vault_kv_path
}

provider "buh" {
  endpoint  = var.buh_endpoint
  api_token = jsondecode(data.vault_kv_secret_v2.buh_config.data_json).api_token
}
