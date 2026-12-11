# Infrastructure

Server infrastructure managed with Ansible, Terraform/Terragrunt, and Nomad.

## Prerequisites & environment

The root `.envrc` loads the Nix development shell (`flake.nix`) via direnv.
Authenticate with Infisical (`infisical login`) and HCP Terraform (`terraform login`,
with workspace execution mode set to local). Entering
`terraform/live/interserver-run4w4y` automatically loads the environment's
`/terraform` secrets via direnv.

Run Terraform through Terragrunt from any live unit directory:

```sh
cd terraform/live/interserver-run4w4y/nomad
terragrunt plan
```

Shared backend configuration and administrative cluster provider blocks
(`nomad`, `consul`, `vault`) are generated from
`terraform/live/interserver-run4w4y/root.hcl`. Cluster providers read their
endpoints from `NOMAD_ADDR`, `CONSUL_HTTP_ADDR`, and `VAULT_ADDR`, and attach
optional HTTP headers (`cluster_http_headers`, populated from
`CF_ACCESS_CLIENT_ID` / `CF_ACCESS_CLIENT_SECRET` in this environment) alongside
each service's native ACL token.

## Modules

| Module | Ownership |
| --- | --- |
| `infisical` | Secret folders, seed placeholders, cluster CA, and isolated CI projects/OIDC identities |
| `cloudflare` | DNS, Cloudflare Tunnel routes, Access applications, and Access service tokens |
| `consul` | ACL policies/tokens, Connect CA configuration, and service intentions (`consul_config_entry`) |
| `vault` | Shared secrets, Nomad workload policies, and VPN/backup runtime credentials |
| `nomad` | Platform/stateful jobs (`jobs/*.hcl` in live), dynamic host volumes, workload identities, and CI ACL tokens |
| `rustfs` | Buckets, IAM users, and bucket policies |
| `postgres` | Databases, roles, and grants |
| `nats` | Optional NATS client credentials and server authorization record |
| `buh` | VPN control-plane rule sets, routing bundles, node overrides, and devices via `terraform-provider-buh` |

Per-job Nomad configurations for the live environment are split into
`terraform/live/interserver-run4w4y/nomad/jobs/*.hcl` and merged automatically by
`terraform/live/interserver-run4w4y/nomad/terragrunt.hcl`.

## Ansible

Ansible playbooks live under `ansible/playbooks/`. Unlike the Terraform live
directories, Ansible does not auto-load secrets on `cd`; pass the target
Infisical environment explicitly:

```sh
cd ansible
infisical run \
  --projectId="$INFISICAL_PROJECT_ID" \
  --env=interserver-run4w4y-0 \
  --path=/ansible \
  -- ansible-playbook playbooks/host.yml
```

Key playbooks:

- `consul.yml`, `vault.yml`, `nomad.yml` — install and configure the core HashiCorp stack.
- `host.yml` — manages host sysctl (`sysctl`), the unified nftables firewall (`firewall`), and daily Nomad/Vault certificate renewal (`certificates`).

## Services & documentation

- [Cluster access & operations](docs/cluster-access.md) — Cloudflare Access, TLS certificate renewal, recovery backups, and runtime version pins.
- [Paseo relay](docs/paseo-relay.md) — native WebSocket relay deployment and image builds.
- [Hysteria 2](docs/hysteria.md) — UDP/443 VPN endpoint with Salamander obfuscation.
- [Xray VLESS-REALITY](docs/xray.md) — TCP/443 VPN endpoint sharing port 443 with Hysteria 2.
- [Durable media](docs/media.md) — token-gated MP4 playback via RustFS and Traefik.
- [Cluster backups](docs/backup.md) — periodic encrypted `rustic` + `rclone` off-site backups deployed via Nomad Pack.
- CI-built workloads (`ente-web`, `paseo-relay`, `backup`, `buh`) live under `packs/` with per-environment sizing in `pack_vars/interserver-run4w4y/` and are digest-pinned and deployed via `nomad-pack` through `.github/workflows/deploy-nomad-pack.yml` and [`cf-access-shim`](https://github.com/run4w4y/cf-access-shim). `buh` is built in [`run4w4y/buh`](https://github.com/run4w4y/buh), which triggers `.github/workflows/deploy-buh.yml` on successful `main` builds.
- Optional workloads (`nats`, `chromium`) are kept configured with `count = 0` in `nomad/jobs/` so they can be enabled when needed.

## CI deployments

GitHub Actions workflows authenticate to Infisical via GitHub OIDC. Each
repository has a dedicated Infisical project containing only its Access service
credential, `NOMAD_ADDR`, scoped `NOMAD_TOKEN`, and (for `infrastructure`) an
optional `GHCR_PULL_TOKEN` in the `prod` environment's root folder, granted
read-only Viewer access to that exact repository subject.

Deploy jobs call `.github/workflows/deploy-nomad-pack.yml`, which uses
[`run4w4y/cf-access-shim`](https://github.com/run4w4y/cf-access-shim) to start a
loopback Access proxy in front of `NOMAD_ADDR` and invoke standard
`nomad-pack run` with automatic cleanup. Inside the Nix dev shell
(`nix/hashicorp.nix`), `nomad`, `nomad-pack`, `vault`, and `consul`
transparently route through `cf-access-shim` whenever Cloudflare Access
service-token credentials are loaded in the environment (for example after
entering `terraform/live/interserver-run4w4y`).
