include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

terraform {
  source = "../../../modules/consul"
}

generate "cluster_providers" {
  path      = "providers_cluster.tf"
  if_exists = "overwrite_terragrunt"
  contents = join("\n", [
    include.root.locals.cluster_http_headers_var,
    include.root.locals.cluster_providers.consul,
  ])
}

inputs = {
  infisical_sync_enabled = get_env("INFISICAL_PROJECT_ID", "") != ""
  infisical_host         = get_env("INFISICAL_HOST", "https://app.infisical.com")
  infisical_project_id   = get_env("INFISICAL_PROJECT_ID", "")
  infisical_env_slug     = get_env("INFISICAL_ENV", "prod")
  infisical_ansible_folder_path = get_env(
    "INFISICAL_ANSIBLE_FOLDER_PATH",
    "/ansible"
  )
}
