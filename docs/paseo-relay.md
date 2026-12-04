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
- `.github/workflows/build-paseo-relay.yml` — builds and pushes
  `ghcr.io/<owner>/paseo-relay:<rev>@sha256:<digest>` on changes to
  `services/paseo-relay/**` or manual `workflow_dispatch`.
- `terraform/modules/nomad/jobs/paseo-relay/` — Nomad job module and template.
- `terraform/live/interserver-run4w4y/nomad/jobs/paseo_relay.hcl` — live image
  pin and routed hostnames (`paseo.<domain>` and compatibility alias
  `relay.<domain>`).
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
   and trigger `.github/workflows/build-paseo-relay.yml` (or push to `main`).
2. Copy the digest-pinned `ghcr.io/.../paseo-relay:<rev>@sha256:<digest>` image
   reference from the workflow summary into
   `terraform/live/interserver-run4w4y/nomad/jobs/paseo_relay.hcl` (and update
   `source_revision` if changed).
3. Plan and apply `terraform/live/interserver-run4w4y/nomad`.
4. Verify `https://paseo.<domain>/ready` returns healthy and check Consul/Nomad
   allocation status.
