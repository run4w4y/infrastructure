include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

terraform {
  source = "../../../modules/nomad"
}

generate "cluster_providers" {
  path      = "providers_cluster.tf"
  if_exists = "overwrite_terragrunt"
  contents = join("\n", [
    include.root.locals.cluster_http_headers_var,
    include.root.locals.cluster_providers.nomad,
    include.root.locals.cluster_providers.consul,
    include.root.locals.cluster_providers.vault,
  ])
}

dependency "infisical" {
  config_path = "../infisical"
}

locals {
  jobs = {
    for f in fileset("${get_terragrunt_dir()}/jobs", "*.hcl") :
    trimsuffix(f, ".hcl") => read_terragrunt_config("${get_terragrunt_dir()}/jobs/${f}").locals.config
  }
}

inputs = merge(
  {
    ci_secret_targets = dependency.infisical.outputs.ci_secret_targets
    infisical_host    = get_env("INFISICAL_HOST", "https://app.infisical.com")
    cluster_ca_pem    = base64decode(get_env("CLUSTER_CA_BASE64"))

    # Nomad otherwise reserves 250 MHz and 128 MiB for every Envoy sidecar.
    connect_sidecar = {
      cpu        = 50
      memory     = 64
      memory_max = 128
    }
  },
  local.jobs,
)
