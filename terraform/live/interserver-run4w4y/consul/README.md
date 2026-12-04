# Consul live workspace

Configures Consul ACL policies/tokens, Connect CA parameters, and service mesh
intentions (`consul_config_entry`).

## Prerequisites

Consul must already be provisioned via Ansible (see `ansible/README.md`).

Required environment variables (loaded via direnv from Infisical `/terraform`):

- `CONSUL_HTTP_ADDR` — Consul API endpoint
- `CONSUL_HTTP_TOKEN` — Consul bootstrap/admin ACL token
- `CF_ACCESS_CLIENT_ID` / `CF_ACCESS_CLIENT_SECRET` — optional Cloudflare Access headers attached via `root.hcl`
- `INFISICAL_PROJECT_ID` — optional; when set, publishes `VAULT_CONSUL_TOKEN` and `NOMAD_CONSUL_TOKEN` into Infisical (`/ansible` by default)

## Usage

```sh
terragrunt plan
terragrunt apply
```

## Reading generated tokens manually

```sh
terragrunt output -raw consul_acl_token_dns
terragrunt output -raw consul_acl_token_vault
terragrunt output -raw consul_acl_token_nomad
```
