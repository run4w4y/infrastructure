locals {
  administrative_endpoints = {
    CONSUL_HTTP_ADDR = "https://consul.${var.domain_name}"
    NOMAD_ADDR       = "https://nomad.${var.domain_name}"
    VAULT_ADDR       = "https://vault.${var.domain_name}"
  }
}

resource "infisical_secret" "administrative_endpoint" {
  for_each = local.administrative_endpoints

  name         = each.key
  value        = each.value
  env_slug     = var.environment_slug
  workspace_id = var.infisical_project_id
  folder_path  = local.terraform_path

  metadata = merge(local.common_metadata, {
    description = "Public administrative HTTPS endpoint managed by Terraform."
    kind        = "managed-endpoint"
  })

  depends_on = [infisical_secret_folder.terraform]

  lifecycle {
    prevent_destroy = true
  }
}
