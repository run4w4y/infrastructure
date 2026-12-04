locals {
  domain = get_env("DOMAIN_NAME")

  config = {
    image = "ghcr.io/run4w4y/paseo-relay:51960c8a6f0b885dc26a090a967728ea086c801e@sha256:82d10168dd980445b4282cf659b21379c5665eb322804e18cf7ac2c834831c2a"
    hostnames = [
      "paseo.${local.domain}",
      "relay.${local.domain}",
    ]
  }
}
