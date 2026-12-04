# Update image to the digest-pinned ghcr.io/run4w4y/ente-web:<sha>@sha256:<digest>
# reference printed by .github/workflows/build-ente-web.yml after rebuilding ./ente.
locals {
  config = {
    image          = "ghcr.io/run4w4y/ente-web:228b8c7f39f8591da1d43e34897c0dba89370a60@sha256:53a5e4521c83851b05fec58723f4a9aefa61e81b5e1e6f6f3a54349b30810b94"
    primary_domain = get_env("DOMAIN_NAME")
    count          = 1
    cpu            = 20
    memory         = 128
  }
}
