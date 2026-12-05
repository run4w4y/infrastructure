include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/infisical"
}

inputs = {
  infisical_host       = get_env("INFISICAL_HOST", "https://app.infisical.com")
  infisical_project_id = get_env("INFISICAL_PROJECT_ID", "")
  domain_name          = get_env("DOMAIN_NAME")
  infisical_org_id     = get_env("INFISICAL_ORG_ID", "3a9212ec-315b-43c0-a49b-f16c70978124")
  cluster_ca_pem       = base64decode(get_env("CLUSTER_CA_BASE64"))
  ghcr_pull_token      = get_env("GHCR_PULL_TOKEN", "")
  environment_slug     = get_env("INFISICAL_ENV", "prod")
}
