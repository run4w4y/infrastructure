variable "infisical_org_id" {
  type = string
}

variable "cluster_ca_pem" {
  type = string
}

variable "ghcr_pull_token" {
  description = "Optional GitHub PAT with read:packages synced into the infrastructure CI project when populated."
  type        = string
  sensitive   = true
  default     = ""
}

resource "infisical_secret" "cluster_ca" {
  name         = "CLUSTER_CA_BASE64"
  value        = base64encode(var.cluster_ca_pem)
  env_slug     = var.environment_slug
  workspace_id = var.infisical_project_id
  folder_path  = local.terraform_path
}

locals {
  ci_repositories = {
    infrastructure = {
      repository = "run4w4y/infrastructure"
      subject    = "repo:run4w4y/infrastructure:ref:refs/heads/main"
    }
    cv = {
      repository = "run4w4y/cv"
      subject    = "repo:run4w4y/cv:environment:production"
    }
  }
}

resource "infisical_project" "ci" {
  for_each = local.ci_repositories

  name        = "${each.key} deployment"
  slug        = "${each.key}-deployment"
  description = "Deployment credentials for ${each.value.repository}"
}

resource "infisical_identity" "ci" {
  for_each = local.ci_repositories

  name   = "${each.key}-deployment"
  org_id = var.infisical_org_id
  role   = "no-access"
}

resource "infisical_identity_oidc_auth" "ci" {
  for_each = local.ci_repositories

  identity_id        = infisical_identity.ci[each.key].id
  oidc_discovery_url = "https://token.actions.githubusercontent.com"
  bound_issuer       = "https://token.actions.githubusercontent.com"
  bound_audiences    = ["https://github.com/run4w4y"]
  bound_subject      = each.value.subject
  bound_claims = {
    repository = each.value.repository
  }

  access_token_ttl     = 900
  access_token_max_ttl = 900
}

resource "infisical_project_identity" "ci" {
  for_each = local.ci_repositories

  identity_id = infisical_identity.ci[each.key].id
  project_id  = infisical_project.ci[each.key].id
  roles = [{
    role_slug = "viewer"
  }]
}

resource "infisical_secret" "ci_nomad_addr" {
  for_each = local.ci_repositories

  name         = "NOMAD_ADDR"
  value        = local.administrative_endpoints.NOMAD_ADDR
  env_slug     = "prod"
  workspace_id = infisical_project.ci[each.key].id
  folder_path  = "/"

  metadata = merge(local.common_metadata, {
    description = "Public Nomad HTTPS endpoint for CI deployments."
    kind        = "managed-endpoint"
    repository  = each.key
  })
}

resource "infisical_secret" "ci_ghcr_pull_token" {
  count = (
    nonsensitive(trimspace(var.ghcr_pull_token)) != "" &&
    nonsensitive(trimspace(var.ghcr_pull_token)) != local.placeholder_value
  ) ? 1 : 0

  name         = "GHCR_PULL_TOKEN"
  value        = trimspace(var.ghcr_pull_token)
  env_slug     = "prod"
  workspace_id = infisical_project.ci["infrastructure"].id
  folder_path  = "/"

  metadata = merge(local.common_metadata, {
    description = "Durable GitHub Packages read token used by Nomad Pack CI deploys for private GHCR images."
    kind        = "managed-secret"
    repository  = "infrastructure"
  })
}

output "ci_identities" {
  value = { for name, identity in infisical_identity.ci : name => identity.id }
}

output "ci_secret_targets" {
  value = { for name, project in infisical_project.ci : name => {
    project_id       = project.id
    environment_slug = "prod"
    folder_path      = "/"
  } }
}
