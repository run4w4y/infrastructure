include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

terraform {
  source = "../../../modules/postgres"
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
  postgres_address = get_env("POSTGRES_ADDRESS", "127.0.0.1")
  postgres_port    = get_env("POSTGRES_PORT", "5432")
}
