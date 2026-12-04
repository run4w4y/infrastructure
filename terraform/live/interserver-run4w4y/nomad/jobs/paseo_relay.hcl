locals {
  domain = get_env("DOMAIN_NAME")

  config = {
    image = "sha256:7f644a5361f7ac234143b41fbf56c76a4bf831a76847b4a49fcd21826ca18bee"
    hostnames = [
      "paseo.${local.domain}",
      "relay.${local.domain}",
    ]
  }
}
