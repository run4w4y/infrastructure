locals {
  ansible_path   = "/${var.ansible_folder_name}"
  terraform_path = "/${var.terraform_folder_name}"

  placeholder_value = "TODO_FILL_ME"

  common_metadata = {
    managed_by  = "terraform"
    module      = "terraform/modules/infisical"
    environment = var.environment_slug
  }

  folders = {
    (local.terraform_path) = {
      parent_path = "/"
      name        = var.terraform_folder_name
      description = "Terraform runtime variables."
    }
    (local.ansible_path) = {
      parent_path = "/"
      name        = var.ansible_folder_name
      description = "Ansible runtime variables."
    }
  }

  secret_shape = {
    "/" = {
      SERVER_IP_ADDRESS = {
        value       = local.placeholder_value
        description = "Primary server IP address used by Terraform and Ansible."
        kind        = "user-placeholder"
      }
    }

    (local.terraform_path) = {
      ACME_EMAIL = {
        value       = local.placeholder_value
        description = "Contact email for automated ACME certificate issuance."
        kind        = "user-placeholder"
      }
      BACKUP_GDRIVE_CLIENT_ID = {
        value       = local.placeholder_value
        description = "Google Cloud OAuth Desktop client ID used by rclone for Google Drive backups."
        kind        = "user-placeholder"
      }
      BACKUP_GDRIVE_CLIENT_SECRET = {
        value       = local.placeholder_value
        description = "Google Cloud OAuth Desktop client secret used by rclone for Google Drive backups."
        kind        = "user-placeholder"
      }
      BACKUP_GDRIVE_TOKEN = {
        value       = local.placeholder_value
        description = "Long-lived rclone OAuth token JSON for Google Drive backups (generated via rclone authorize)."
        kind        = "user-placeholder"
      }
      GHCR_PULL_TOKEN = {
        value       = local.placeholder_value
        description = "Optional GitHub PAT with read:packages for pulling private GHCR images from Nomad."
        kind        = "user-placeholder"
      }
      CF_ACCOUNT_ID = {
        value       = local.placeholder_value
        description = "Cloudflare account ID."
        kind        = "user-placeholder"
      }
      CF_API_TOKEN = {
        value       = local.placeholder_value
        description = "Cloudflare API token with zone, DNS, tunnel, Pages, and account-token issuance permissions."
        kind        = "user-placeholder"
      }
      CONSUL_HTTP_TOKEN = {
        value       = local.placeholder_value
        description = "Consul bootstrap/admin ACL token."
        kind        = "user-placeholder"
      }
      DOMAIN_NAME = {
        value       = local.placeholder_value
        description = "Primary domain for the deployment."
        kind        = "user-placeholder"
      }
      ENTE_ADMIN_USER_ID = {
        value       = local.placeholder_value
        description = "Ente admin user ID."
        kind        = "user-placeholder"
      }
      NOMAD_TOKEN = {
        value       = local.placeholder_value
        description = "Nomad bootstrap/admin ACL token."
        kind        = "user-placeholder"
      }
      SERVER_IP_ADDRESS = {
        value       = format("$${%s.SERVER_IP_ADDRESS}", var.environment_slug)
        description = "Server IP address derived from the root SERVER_IP_ADDRESS secret."
        kind        = "derived-reference"
      }
      PB_API_KEY = {
        value       = local.placeholder_value
        description = "Porkbun API key."
        kind        = "user-placeholder"
      }
      PB_SECRET_KEY = {
        value       = local.placeholder_value
        description = "Porkbun secret API key."
        kind        = "user-placeholder"
      }
      VAULT_TOKEN = {
        value       = local.placeholder_value
        description = "Vault root/admin token."
        kind        = "user-placeholder"
      }
      BUH_EXTRA_BUNDLES_JSON = {
        value       = "[]"
        description = "Optional JSON array of private buh_rule_bundle definitions ({slug, name, description?, rules_dsl}) applied by terraform/modules/buh (e.g. work-snx bypasses)."
        kind        = "user-placeholder"
      }
      XRAY_REALITY_PRIVATE_KEY = {
        value       = local.placeholder_value
        description = "X25519 private key for Xray VLESS-REALITY inbound (generated via xray x25519)."
        kind        = "user-placeholder"
      }
      XRAY_REALITY_PUBLIC_KEY = {
        value       = local.placeholder_value
        description = "X25519 public key (Password) for Xray VLESS-REALITY clients (generated via xray x25519)."
        kind        = "user-placeholder"
      }
      XRAY_REALITY_MLDSA65_SEED = {
        value       = local.placeholder_value
        description = "ML-DSA-65 private seed for Xray REALITY post-quantum certificate signing (generated via xray mldsa65)."
        kind        = "user-placeholder"
      }
      XRAY_REALITY_MLDSA65_VERIFY = {
        value       = local.placeholder_value
        description = "ML-DSA-65 public verify key for Xray REALITY clients (generated via xray mldsa65)."
        kind        = "user-placeholder"
      }
    }

    (local.ansible_path) = {
      CONSUL_ACL_MASTER_TOKEN = {
        value       = local.placeholder_value
        description = "Consul ACL master token created during bootstrap."
        kind        = "user-placeholder"
      }
      CONSUL_ACL_REPLICATION_TOKEN = {
        value       = local.placeholder_value
        description = "Consul ACL replication token created during bootstrap."
        kind        = "user-placeholder"
      }
      SERVER_IP_ADDRESS = {
        value       = format("$${%s.SERVER_IP_ADDRESS}", var.environment_slug)
        description = "Server IP address derived from the root SERVER_IP_ADDRESS secret."
        kind        = "derived-reference"
      }
      SERVER_SSH_PASSWORD = {
        value       = local.placeholder_value
        description = "SSH password for the deployment server."
        kind        = "user-placeholder"
      }
    }
  }

  secrets = merge([
    for path, secrets in local.secret_shape : {
      for name, secret in secrets :
      "${path}:${name}" => merge(secret, {
        name        = name
        folder_path = path
      })
    }
  ]...)
}
