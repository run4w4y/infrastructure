# Xray VLESS-REALITY endpoint

This repository deploys an **Xray-core** (`v26.11.9`) endpoint as a hardened
Nomad Docker job using **VLESS + `xtls-rprx-vision` + REALITY** over native
**TCP/443**. The container runs as UID `65534` with host networking and shares
port `443` with Hysteria 2 (**UDP/443**) via Nomad `ignore_collision = true`
and `net.ipv4.ip_unprivileged_port_start = 443` configured by
`ansible/playbooks/host.yml`.

Unauthenticated probes to `TCP/443` are transparently forwarded to the REALITY
camouflage target (`www.<domain>:443`, served through the Cloudflare wildcard
proxy with TLS 1.3 + HTTP/2 and a 2,463-byte Google Trust Services ECDSA
certificate chain). Workloads named `xray` can read only `secret/data/xray/*`
in Vault through the Nomad workload identity policy. Access and DNS logging are
disabled (`access: "none"`, `dnsLog: false`, `loglevel: "error"`). Xray
resolves outbound domains via public DNS (`1.1.1.1`, `8.8.8.8`) and routes
loopback, the host's own public IP, RFC1918/CGNAT private CIDRs, link-local,
IPv6 ULA ranges, and internal `.consul`/`.local`/`.internal` domains to
`blackhole`.

## Post-quantum & client compatibility

- **`mldsa65Seed`** is enabled on the server. Native Xray `v26+` clients can
  set `mldsa65Verify` for post-quantum certificate verification; clients that
  do not configure `mldsa65Verify` (such as Mihomo) skip the extension and
  connect normally.
- **`minClientVer`** is set to `"1.8.2"` for Mihomo compatibility (Xray
  `v26.7.11+` otherwise defaults to `"26.3.27"`). Configure Mihomo with
  `client-fingerprint: chrome` and `support-x25519mlkem768: true`.

## Secrets & provisioning

1. Apply the Infisical workspace so the four `XRAY_REALITY_*` entries exist in
   `/terraform`:
   - `XRAY_REALITY_PRIVATE_KEY`
   - `XRAY_REALITY_PUBLIC_KEY`
   - `XRAY_REALITY_MLDSA65_SEED`
   - `XRAY_REALITY_MLDSA65_VERIFY`
2. Populate those four Infisical `/terraform` secrets from `xray x25519` and
   `xray mldsa65` using the pinned `ghcr.io/xtls/xray-core` image.
3. Apply the Vault workspace (`terraform/live/interserver-run4w4y/vault`). It
   generates per-client VLESS UUIDs (configured via `xray_client_names`) and a
   16-hex-character `shortId`, writing the runtime payload to
   `secret/data/xray/runtime`.
4. Run `ansible/playbooks/host.yml --tags sysctl` so non-root UID `65534` can bind
   port `443` directly.
5. Apply the Cloudflare workspace (`vpn_dns_enabled = true`) to publish the
   shared DNS-only `sync.<domain>` `A` record.
6. Enable the job (`enabled = true`) in
   `terraform/live/interserver-run4w4y/nomad/jobs/xray.hcl` and apply the Nomad
   workspace. `target_host` and `server_names` derive `www.<domain>` from
   `DOMAIN_NAME` automatically.

## Verification

- Check Nomad job status (`xray`) and Consul `xray-tcp` check on
  `127.0.0.1:443`.
- Verify on the host that `ss -tulnp | grep :443` shows `xray` on `tcp *:443`
  and `hysteria` on `udp *:443`, both running as UID `65534`.
- From an external host, open a plain TLS 1.3 connection to
  `sync.<domain>:443` with SNI `www.<domain>` and confirm it presents the
  valid Cloudflare certificate over HTTP/2 (`h2`).
- Test authenticated TCP and UDP egress through `sync.<domain>:443`, and
  confirm loopback, host public IP, RFC1918 CIDRs, and `*.consul` targets are
  blocked by the `blackhole` routing rule.

## Retrieving client credentials

No secrets are committed to this repository. Retrieve the generated per-client
UUIDs and REALITY public parameters from the Vault workspace:

```sh
cd terraform/live/interserver-run4w4y/vault
terragrunt output -json xray_clients
terragrunt output -raw xray_reality_public_key
terragrunt output -raw xray_short_id
terragrunt output -raw xray_reality_mldsa65_verify
```

## Example client profiles

### Mihomo

Replace `sync.example.com`, `www.example.com`, `REPLACE_CLIENT_UUID`,
`public-key`, and `short-id` with your environment's values:

```yaml
proxies:
  - name: VLESS
    type: vless
    server: sync.example.com
    port: 443
    uuid: REPLACE_CLIENT_UUID
    network: tcp
    tls: true
    udp: true
    flow: xtls-rprx-vision
    servername: www.example.com
    client-fingerprint: chrome
    packet-encoding: xudp
    reality-opts:
      public-key: REPLACE_PUBLIC_KEY_FROM_VAULT
      short-id: "REPLACE_SHORT_ID_FROM_VAULT"
      support-x25519mlkem768: true
    smux:
      enabled: false
```

### Native Xray v26+ client

Native Xray `v26+` clients can additionally pin `mldsa65Verify` in
`realitySettings` (`terragrunt output -raw xray_reality_mldsa65_verify`) with
`fingerprint: "chrome"`, `serverName: "www.<domain>"`, and
`flow: "xtls-rprx-vision"`.

## Rollback

Set `enabled = false` in
`terraform/live/interserver-run4w4y/nomad/jobs/xray.hcl` and apply the Nomad
workspace. Vault secrets and client UUIDs remain preserved (`prevent_destroy`).
