# Cluster access & operations

## Administrative web interfaces

Administrative UIs are exposed through Cloudflare Tunnel and protected by
Cloudflare Access:

- `https://nomad.<domain>`
- `https://vault.<domain>`
- `https://consul.<domain>`

Sign in with the configured operator identity through Cloudflare Access, then
authenticate with the service's native token. Access sessions last eight hours.

Terraform manages the Access applications and tunnel ingress in
`terraform/modules/cloudflare`. Administrative tunnel origins use verified
HTTPS against the internal cluster CA and enforce the matching Access
application audience. The Consul tunnel route explicitly blocks
`/v1/agent/connect/ca/leaf` and its subpaths.

## Running Terraform & API clients through Access

Entering `terraform/live/interserver-run4w4y` loads operator credentials from
Infisical's `/terraform` folder via direnv. `root.hcl` maps
`CF_ACCESS_CLIENT_ID` and `CF_ACCESS_CLIENT_SECRET` into a generic
`cluster_http_headers` map passed to the generated `nomad`, `consul`, and
`vault` provider blocks. Native ACL tokens (`NOMAD_TOKEN`, `CONSUL_HTTP_TOKEN`,
`VAULT_TOKEN`) still authorize all API operations.

```sh
cd terraform/live/interserver-run4w4y/nomad && terragrunt plan
cd terraform/live/interserver-run4w4y/consul && terragrunt plan
cd terraform/live/interserver-run4w4y/vault && terragrunt plan
```

`NOMAD_ADDR`, `CONSUL_HTTP_ADDR`, and `VAULT_ADDR` select the public HTTPS
endpoints, which use the system trust store. Infisical stores the public cluster
CA certificate as single-line `CLUSTER_CA_BASE64`; live Terraform inputs decode
it where internal TLS verification is required (such as Nomad workload-identity
JWKS discovery in Consul and Vault).

Direct HTTP calls (for example with `curl`) against Access-protected endpoints
must include both the Access headers (`CF-Access-Client-Id`,
`CF-Access-Client-Secret`) and the service's native auth header (`X-Nomad-Token`,
`X-Consul-Token`, or `X-Vault-Token`).

### Local CLI proxy (`cf-access-shim`)

The Nix dev shell (`flake.nix`, `nix/hashicorp.nix`) pulls in
[`run4w4y/cf-access-shim`](https://github.com/run4w4y/cf-access-shim) and wraps
`nomad`, `nomad-pack`, `vault`, and `consul` so that whenever
`CF_ACCESS_CLIENT_ID`, `CF_ACCESS_CLIENT_SECRET`, and a non-loopback `*_ADDR`
are set (such as inside `terraform/live/interserver-run4w4y` via direnv),
commands transparently run through an ephemeral loopback `cf-access-shim` that
attaches the Cloudflare Access headers and exits when the command finishes:

```sh
# Works directly when /terraform env vars are loaded
nomad status
nomad-pack status
vault status
consul members

# Bypass the automatic wrapper if needed
CF_ACCESS_SHIM_DISABLE=1 nomad status

# Or invoke cf-access-shim directly (e.g. for curl or fixed foreground ports 14646 / 18200 / 18501)
cf-access-shim -- curl -fsS -H "X-Nomad-Token: $NOMAD_TOKEN" "$NOMAD_ADDR/v1/status/leader"
cf-access-shim
```

## CI credentials & Nomad Access proxy

Each deploying repository has an isolated Infisical project populated by
Terraform (`infisical`, `cloudflare`, `nomad`) with only its Access service
credential, `NOMAD_ADDR`, a scoped `NOMAD_TOKEN`, and (for `infrastructure`) an
optional `GHCR_PULL_TOKEN` when populated in `/terraform`. GitHub Actions
authenticates to Infisical via OIDC with the Viewer role restricted to that
repository's exact subject.

Deploy jobs call `.github/workflows/deploy-nomad-pack.yml`, which uses
`Infisical/secrets-action` and
[`run4w4y/cf-access-shim`](https://github.com/run4w4y/cf-access-shim) to
download and verify `nomad-pack` and run `nomad-pack run` through an ephemeral
loopback proxy with automatic teardown, passing pack variables via native
`NOMAD_PACK_VAR_*` environment variables and `--var-file` / `extra-args`.
External repositories (such as `run4w4y/cv`) can use `run4w4y/cf-access-shim`
directly as a GitHub Action and Nix flake input.

## Automated certificate renewal

`ansible/playbooks/host.yml` (tag `certificates`) installs
`/usr/local/sbin/renew-cluster-certs` and a daily systemd timer
(`cluster-certificates.timer`) on the host. The renewal service uses `flock` to
prevent overlapping runs and renews Nomad and Vault leaf certificates from the
Consul CA when fewer than 21 days remain (90-day lifetime). The CA private key
stays on the server.

Before activating a renewed certificate, the script validates the keypair and
SANs, reloads the target service, verifies the served certificate and API
health, and retains the previous generation for rollback. Vault must keep its
explicit `service_registration "consul"` stanza before reloading.

Inspect renewal status over SSH:

```sh
systemctl status cluster-certificates.timer
journalctl -u cluster-certificates.service
```

## Recovery material

Keep encrypted Consul and Nomad snapshots, Vault unseal/recovery material,
certificate private keys, and volume backups outside Git. `VAULT_UNSEAL_KEY` is
stored in the Infisical project's root folder for the deployment environment.

MinIO pins an exact image digest (`minio/minio@sha256:...`). Keep an offline
copy of that image archive alongside cluster backups in case a replacement host
cannot pull the archived upstream digest directly.

For automated off-site backups of Consul/Vault snapshots, PostgreSQL databases,
and MinIO buckets, see [Cluster backups](backup.md).

## Runtime pins

| Component | Version |
| --- | --- |
| Nomad | `2.0.7` |
| Nomad Pack | `0.4.2` |
| Consul | `2.0.4` |
| Vault | `2.2.0` |
| Traefik | `3.7.15` |
| Envoy | `1.38.6` |
| Consul CNI | `2.0.4` |
