# Infisical module

Manages the deployment project's `/terraform` and `/ansible` folders, secret
seed placeholders, public administrative endpoint values, the public cluster CA
(`CLUSTER_CA_BASE64`), the generated backup repository passphrase
(`BACKUP_RUSTIC_PASSWORD`), and isolated CI projects with GitHub OIDC
identities.

## Seed vs. managed secrets

- `infisical_secret.this` seeds user-filled placeholders and derived
  `SERVER_IP_ADDRESS` references via `value_wo` once and ignores subsequent
  value changes.
- `infisical_secret.administrative_endpoint` continuously manages
  `CONSUL_HTTP_ADDR`, `NOMAD_ADDR`, and `VAULT_ADDR` from `domain_name`
  (`https://{consul,nomad,vault}.<domain_name>`).
- `infisical_secret.cluster_ca` stores single-line base64 `CLUSTER_CA_BASE64`
  from `cluster_ca_pem`.
- `infisical_secret.backup_rustic_password` stores the Terraform-generated
  64-character encryption passphrase for off-site backups (`prevent_destroy`).

## CI isolation

Each CI repository receives a dedicated Infisical project and GitHub OIDC
identity with the built-in `Viewer` role scoped strictly to that project.
This module publishes `NOMAD_ADDR` into each CI project (plus `GHCR_PULL_TOKEN`
into `infrastructure` when populated), while downstream modules (`cloudflare`,
`nomad`) publish each repository's Access service credential and scoped
`NOMAD_TOKEN`.
