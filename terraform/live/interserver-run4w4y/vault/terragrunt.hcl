include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

terraform {
  source = "../../../modules/vault"
}

generate "cluster_providers" {
  path      = "providers_cluster.tf"
  if_exists = "overwrite_terragrunt"
  contents = join("\n", [
    include.root.locals.cluster_http_headers_var,
    include.root.locals.cluster_providers.vault,
  ])
}

inputs = {
  consul_vault_token = get_env("CONSUL_HTTP_TOKEN")
  cluster_ca_pem     = base64decode(get_env("CLUSTER_CA_BASE64"))

  xray_client_names           = ["pc", "laptop", "phone", "meta-quest"]
  xray_reality_private_key    = get_env("XRAY_REALITY_PRIVATE_KEY")
  xray_reality_public_key     = get_env("XRAY_REALITY_PUBLIC_KEY")
  xray_reality_mldsa65_seed   = get_env("XRAY_REALITY_MLDSA65_SEED")
  xray_reality_mldsa65_verify = get_env("XRAY_REALITY_MLDSA65_VERIFY")

  backup_secrets_enabled = alltrue([
    for v in [
      get_env("BACKUP_RUSTIC_PASSWORD", ""),
      get_env("BACKUP_GDRIVE_CLIENT_ID", ""),
      get_env("BACKUP_GDRIVE_CLIENT_SECRET", ""),
      get_env("BACKUP_GDRIVE_TOKEN", ""),
    ] : v != "" && v != "TODO_FILL_ME"
  ])
  backup_rustic_password      = get_env("BACKUP_RUSTIC_PASSWORD", "")
  backup_gdrive_client_id     = get_env("BACKUP_GDRIVE_CLIENT_ID", "")
  backup_gdrive_client_secret = get_env("BACKUP_GDRIVE_CLIENT_SECRET", "")
  backup_gdrive_token         = get_env("BACKUP_GDRIVE_TOKEN", "")
}
