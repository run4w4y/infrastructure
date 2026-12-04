# Infisical live workspace

Provisions the Infisical secret layout, managed cluster endpoints, cluster CA,
backup passphrase, and isolated CI projects for this environment.

## Prerequisites

- Authenticated Infisical CLI session (the root `.envrc` exports its token as
  `INFISICAL_TOKEN`).
- Required environment variables loaded via direnv: `INFISICAL_PROJECT_ID`,
  `INFISICAL_ENV`, `DOMAIN_NAME`, `CLUSTER_CA_BASE64`, and optionally
  `INFISICAL_ORG_ID`.

## Usage

```sh
terragrunt plan
terragrunt apply
terragrunt output placeholder_secrets
terragrunt output derived_secrets
terragrunt output administrative_endpoints
```

Import any pre-existing remote folders or secrets into state rather than
recreating them. See `terraform/modules/infisical/README.md` for module details.
