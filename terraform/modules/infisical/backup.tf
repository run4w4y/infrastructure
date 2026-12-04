resource "random_password" "backup_rustic_password" {
  length  = 64
  special = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "infisical_secret" "backup_rustic_password" {
  name         = "BACKUP_RUSTIC_PASSWORD"
  value        = random_password.backup_rustic_password.result
  env_slug     = var.environment_slug
  workspace_id = var.infisical_project_id
  folder_path  = local.terraform_path

  metadata = merge(local.common_metadata, {
    description = "Terraform-generated encryption passphrase for rustic backup repositories (stored in Infisical for off-cluster DR and synced to Vault for runtime)."
    kind        = "managed-secret"
  })

  depends_on = [infisical_secret_folder.terraform]

  lifecycle {
    prevent_destroy = true
  }
}
