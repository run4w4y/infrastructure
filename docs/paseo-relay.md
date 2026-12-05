# Paseo relay

Nomad job `paseo-relay` runs the upstream native Paseo relay (protocol v2).
Cloudflare Tunnel forwards HTTPS and WebSocket traffic through Traefik and
Consul Connect to the relay's HTTP listener on port `4000`.

The relay is stateless and only routes encrypted traffic by daemon `serverId`;
it stores no repositories, sessions, or credentials.

## Configuration & build files

- `services/paseo-relay/source.json` — pins the upstream
  `getpaseo/paseo-relay` Git revision and source hash.
- `services/paseo-relay/Dockerfile` — builds the release image from pinned
  Elixir and Debian base image digests.
- `.github/workflows/build-paseo-relay.yml` — builds, pushes
  `ghcr.io/<owner>/paseo-relay:<rev>@sha256:<digest>`, and deploys the
  `paseo-relay` Nomad Pack on changes to `services/paseo-relay/**`,
  `packs/paseo-relay/**`, `pack_vars/interserver-run4w4y/paseo-relay.hcl`, or
  manual `workflow_dispatch`.
- `packs/paseo-relay/` — Nomad Pack metadata, variables, and job template.
- `pack_vars/interserver-run4w4y/paseo-relay.hcl` — environment pack variables
  (routed hostname `paseo.<domain>` is supplied from CI secrets).
- `terraform/modules/consul/intentions/main.tf` — Consul `service-defaults`
  (`Protocol = "http"`) and `service-intentions` permitting `traefik` to reach
  `paseo-relay`.

## Hardening & resource limits

- Runs as UID `65534` with `readonly_rootfs = true`, `cap_drop = ["ALL"]`,
  `no-new-privileges`, `pids_limit = 128`, and a 16 MiB `/tmp` tmpfs.
- Task resources: `100` MHz CPU, `32` MiB soft / `512` MiB hard memory limit.
- Envoy sidecar: `25` MHz CPU, `32` MiB soft / `128` MiB hard memory limit.
- Relay limits: 4 acceptors x 32 connections (128 WebSockets), 128 MiB ingress
  budget, 384 MiB BEAM memory watermark.
- Traefik exposes only `/ws`, `/health`, and `/ready` on the configured
  hostnames; `/metrics` is not exposed publicly.

## Updating the relay image

1. Update `services/paseo-relay/source.json` with the target upstream revision
   and push to `main` (or trigger `.github/workflows/build-paseo-relay.yml` via
   `workflow_dispatch`).
2. The workflow builds the image, pins its exact `@sha256:<digest>`, and deploys
   `packs/paseo-relay` via `.github/workflows/deploy-nomad-pack.yml` and
   `run4w4y/cf-access-shim` (injecting private GHCR pull auth automatically when
   `GHCR_PULL_TOKEN` is configured in Infisical).
3. Verify `https://paseo.<domain>/ready` returns healthy and check Consul/Nomad
   allocation status.
