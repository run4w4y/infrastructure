# buh rollout and state handoff

The `buh` Pack owns the control plane. The `buh` Terragrunt unit owns rule
sets, bundles, device profiles, and the host1 label and protocol overrides.
Xray and Hysteria are system jobs. Nomad still discovers the public VPN
endpoints. For management, host1 uses two listeners inside the buh allocation:
`127.0.0.1:18085` → `xray-api` (gRPC), and `127.0.0.1:18087` → `hysteria-api`
(HTTP). The Connect sidecar authenticates each named destination over mTLS.
Do not substitute dynamic host ports: both sidecars advertise the same host IP.
These service-level upstreams assume one edge instance per service in dc1.
Before adding a second edge, give each node a distinct upstream target so
reconciliation cannot be load-balanced onto the wrong node.

Hysteria serves UDP/443 with the
Vault-managed certificate, verifies per-device credentials through the buh
HTTP callback, and exposes traffic stats through its Connect sidecar. Legacy
shared-password profiles no longer authenticate. Refresh the buh subscription
and select `HY2-US` explicitly when testing (Xray remains available).

## Release checks

App CI publishes a full commit tag to GHCR and dispatches `deploy-buh.yml`
with the manifest digest. Check the workflow conclusion, the Nomad deployment
health, and the job image digest; registry publication alone is not deployment.
From the operator API verify `host1:xray` is healthy with four synced users
and `host1:hysteria2` is healthy. The Hysteria count is **online** sessions,
not enrolled devices; zero is normal when no HY2 clients are connected.
Refresh the original subscription and verify the hybrid REALITY option on XRAY-US.
PC and laptop end in `MATCH,DIRECT`: work, LAN and TCP/22 go direct before
selected infrastructure, AI, social services and PC games use PERSONAL. The phone bypasses
LAN, Russian and Chinese destinations before `MATCH,PERSONAL`; Quest only
bypasses LAN. The shared LAN rules include the exact hostname `unifi`, which
still needs local DNS resolution. The desktop `work-snx`
bundle comes from `BUH_EXTRA_BUNDLES_JSON` in Infisical; keep work routes,
DNS suffixes, subscription bodies and URLs out of Git and logs. On each
Windows host, verify SNX routes and split DNS with the VPN connected; a
Mihomo DIRECT decision does not itself select the work adapter.

## HCP recovery checklist

- Freeze changes while migrating. Securely back up the gitignored local state
  and backup from `terraform/live/interserver-run4w4y/buh` (not its cache).
  These contain secrets. Retain an encrypted, access-controlled copy until the
  remote workspace and a clean plan are verified.
- For existing units, reconnect to their **existing** HCP state and check its
  lineage and resource inventory before planning. Never initialize an empty
  replacement. Start by comparing live objects with state; import only objects
  absent from state, and reconcile existing tracked objects in place.
- Vault: inventory `transit`, `transit/keys/buh-devices`, `buh-userpass` and
  its admin user, `secret/buh/config`, the workload policy and the
  `hysteria-acme` policy/JWT role. Preserve all live password, signing key,
  API token, obfuscation and auth values (including `secret/hysteria/runtime`).
  Adopt the corresponding `random_*` resources using provider-specific import
  formats in a protected operator session. Check Transit deletion protection
  directly. Never replace the Transit key; existing ciphertext depends on it.
  Keep `secret/operator/buh-bootstrap` until admin recovery is verified.
  The ACME job owns the live TLS payload; do not replace it with empty data.
- Consul: compare/import the `buh`, `xray-api`, and `hysteria-api` service
  defaults and intentions, the dedicated `buh` KV ACL policy/role/binding,
  and the changes to the generic Nomad task policy/binding. Preserve the
  existing Consul KV device records.
- Nomad: compare/adopt the `buh-node-discovery` job ACL, Traefik edge route,
  Xray and Hysteria system jobs, and the separate periodic `hysteria-acme`
  job. The `buh` job is Pack-managed, not a Terraform job. Both system jobs
  already exist; unexpected replacements during adoption are a stop condition.
- For the **new buh unit only**, create/select `interserver-run4w4y-buh` in
  the intended organization/project and set workspace execution to Local so
  the Nix filesystem provider mirror is available. Remove the documented
  temporary backend/include overrides. Migrate the populated local state into
  the empty destination (not vice versa) using the backend migration supported
  by the installed Terraform version. Verify all resource addresses are present,
  check sensitive outputs privately, and require a zero-drift plan before
  retiring the local backup. Never commit a state, plan or credentials.
