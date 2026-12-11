terraform {
  required_providers {
    minio = {
      source  = "aminueza/minio"
      version = "3.48.1"
    }

    vault = {
      source  = "hashicorp/vault"
      version = "~> 4.3"
    }
  }
}

variable "rustfs_address" {
  type = string
}

variable "rustfs_use_ssl" {
  type    = bool
  default = true
}

provider "minio" {
  minio_server   = var.rustfs_address
  minio_user     = jsondecode(data.vault_kv_secret_v2.rustfs_secret.data_json).username
  minio_password = jsondecode(data.vault_kv_secret_v2.rustfs_secret.data_json).password
  minio_region   = "ru-central"
  minio_ssl      = var.rustfs_use_ssl
}
