# Cluster backup secrets (sourced from Infisical break-glass placeholders)

variable "backup_secrets_enabled" {
  description = "Publish backup repository encryption and Google Drive OAuth credentials into Vault once populated in Infisical."
  type        = bool
  default     = false
}

variable "backup_rustic_password" {
  description = "Passphrase used to encrypt rustic backup repositories (must also be kept outside Vault in Infisical)."
  type        = string
  sensitive   = true
  default     = ""
}

variable "backup_gdrive_client_id" {
  description = "Google Cloud OAuth Desktop client ID for rclone Google Drive backups."
  type        = string
  sensitive   = true
  default     = ""
}

variable "backup_gdrive_client_secret" {
  description = "Google Cloud OAuth Desktop client secret for rclone Google Drive backups."
  type        = string
  sensitive   = true
  default     = ""
}

variable "backup_gdrive_token" {
  description = "Long-lived rclone OAuth token JSON returned by `rclone authorize`."
  type        = string
  sensitive   = true
  default     = ""
}

resource "vault_kv_secret_v2" "backup_config" {
  count = var.backup_secrets_enabled ? 1 : 0

  mount = vault_mount.kvv2.path
  name  = "backup/config"
  data_json = jsonencode({
    rustic_password      = trimspace(var.backup_rustic_password)
    gdrive_client_id     = trimspace(var.backup_gdrive_client_id)
    gdrive_client_secret = trimspace(var.backup_gdrive_client_secret)
    gdrive_token         = jsonencode(jsondecode(var.backup_gdrive_token))
  })

  lifecycle {
    prevent_destroy = true

    precondition {
      condition     = length(trimspace(var.backup_rustic_password)) >= 16 && trimspace(var.backup_rustic_password) != "TODO_FILL_ME"
      error_message = "backup_rustic_password must be at least 16 characters and not TODO_FILL_ME."
    }

    precondition {
      condition     = length(trimspace(var.backup_gdrive_client_id)) > 10 && trimspace(var.backup_gdrive_client_id) != "TODO_FILL_ME"
      error_message = "backup_gdrive_client_id must be populated with a Google Cloud OAuth client ID."
    }

    precondition {
      condition     = length(trimspace(var.backup_gdrive_client_secret)) > 10 && trimspace(var.backup_gdrive_client_secret) != "TODO_FILL_ME"
      error_message = "backup_gdrive_client_secret must be populated with a Google Cloud OAuth client secret."
    }

    precondition {
      condition     = can(jsondecode(var.backup_gdrive_token)) && try(length(trimspace(jsondecode(var.backup_gdrive_token).refresh_token)) > 0, false)
      error_message = "backup_gdrive_token must be valid rclone OAuth token JSON containing a non-empty refresh_token."
    }
  }
}
