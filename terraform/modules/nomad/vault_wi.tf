resource "vault_jwt_auth_backend" "nomad" {
  path               = "jwt-nomad"
  type               = "jwt"
  jwks_url           = "https://nomad-servers.service.consul:4646/.well-known/jwks.json"
  jwks_ca_pem        = var.cluster_ca_pem
  jwt_supported_algs = ["RS256", "EdDSA"]
  default_role       = "nomad-workloads"
}

resource "vault_policy" "nomad_workloads" {
  name   = "nomad-workloads"
  policy = <<EOF
    path "secret/data/nomad/*" {
      capabilities = ["read"]
    }

    path "secret/data/{{identity.entity.aliases.${vault_jwt_auth_backend.nomad.accessor}.metadata.nomad_job_id}}/*" {
      capabilities = ["read"]
    }

    path "secret/metadata/*" {
      capabilities = ["list"]
    }

    path "transit/encrypt/{{identity.entity.aliases.${vault_jwt_auth_backend.nomad.accessor}.metadata.nomad_job_id}}-*" {
      capabilities = ["update"]
    }

    path "transit/decrypt/{{identity.entity.aliases.${vault_jwt_auth_backend.nomad.accessor}.metadata.nomad_job_id}}-*" {
      capabilities = ["update"]
    }
  EOF
}

resource "vault_jwt_auth_backend_role" "nomad_workloads" {
  backend                 = vault_jwt_auth_backend.nomad.path
  role_name               = "nomad-workloads"
  role_type               = vault_jwt_auth_backend.nomad.type
  user_claim              = "/nomad_job_id"
  user_claim_json_pointer = true
  bound_audiences         = ["vault.io"]
  claim_mappings = {
    nomad_job_id    = "nomad_job_id"
    nomad_namespace = "nomad_namespace"
    nomad_service   = "nomad_service"
    nomad_task      = "nomad_task"
  }
  token_type             = "service"
  token_policies         = [vault_policy.nomad_workloads.name]
  token_period           = 30 * 60 # in seconds
  token_explicit_max_ttl = 0
}

# Scoped Vault policy & JWT role for the periodic Hysteria ACME cert renewer.
# Reads Cloudflare DNS-01 token from secret/data/hysteria/acme and writes the
# issued Let's Encrypt certificate & key to secret/data/hysteria/tls so all
# Hysteria system-job allocations stay stateless.

resource "vault_policy" "hysteria_acme" {
  name   = "hysteria-acme"
  policy = <<EOF
    path "secret/data/hysteria/acme" {
      capabilities = ["read"]
    }

    path "secret/data/hysteria/tls" {
      capabilities = ["create", "read", "update"]
    }
  EOF
}

resource "vault_jwt_auth_backend_role" "hysteria_acme" {
  backend                 = vault_jwt_auth_backend.nomad.path
  role_name               = "hysteria-acme"
  role_type               = vault_jwt_auth_backend.nomad.type
  user_claim              = "/nomad_job_id"
  user_claim_json_pointer = true
  bound_audiences         = ["vault.io"]
  bound_claims = {
    nomad_namespace = "default"
    nomad_job_id    = "hysteria-acme"
  }
  claim_mappings = {
    nomad_job_id    = "nomad_job_id"
    nomad_namespace = "nomad_namespace"
  }
  token_type             = "service"
  token_policies         = [vault_policy.hysteria_acme.name]
  token_period           = 30 * 60 # in seconds
  token_explicit_max_ttl = 0
}
