# Update image to the digest-pinned ghcr.io/run4w4y/ente-web:<sha>@sha256:<digest>
# reference printed by .github/workflows/build-ente-web.yml after rebuilding ./ente.
locals {
  config = {
    image          = "ghcr.io/run4w4y/ente-web:db443df472ce55e263bca26a22462308db84c4d2"
    primary_domain = get_env("DOMAIN_NAME")
    count          = 1
    cpu            = 20
    memory         = 128
  }
}
