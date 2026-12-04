# Hysteria 2 endpoint

This repository deploys a personal Hysteria 2 endpoint as a hardened Nomad
Docker job with **Salamander obfuscation** (`obfs: salamander`) enabled. The
container runs as UID `65534` with host networking and binds **UDP/443**
directly (sharing host port `443` with Xray on **TCP/443** via Nomad
`ignore_collision = true` and `net.ipv4.ip_unprivileged_port_start = 443` set
by `ansible/playbooks/host.yml`). Its HTTPS masquerade and Consul health
listener binds loopback only (`127.0.0.1:8443`), so Hysteria never exposes a
public TCP port.

TLS certificates use an ACME DNS-01 challenge for the shared neutral VPN
hostname (`sync.<domain>`), which is an exact Cloudflare DNS-only `A` record
(not a Cloudflare Tunnel ingress or proxied record). Workloads named `hysteria`
can read only their own `secret/data/hysteria/*` Vault subtree through the
existing Nomad workload identity policy. Hysteria uses a public DNS resolver
(`1.1.1.1:53`) and an inline ACL that rejects loopback, the host's own public
IP, RFC1918/CGNAT private networks, link-local, IPv6 ULA ranges, and internal
`.consul`/`.local`/`.internal` domains.

## Prerequisites

1. Confirm that UDP port `443` is free on the server and allowed by the
   provider firewall. Consul checks HTTPS on `127.0.0.1:8443`.
2. Ensure `CF_API_TOKEN` in Infisical has `Account API Tokens Write` in
   addition to the permissions already used by this module. Terraform uses it
   to create the narrower workload token.
3. In the Infisical `/terraform` folder, ensure `ACME_EMAIL` is populated.

Terraform creates the Hysteria runtime token with only `DNS Write` and `Zone
Read` for the managed zone and writes it directly to Vault at
`secret/data/hysteria/acme`.

## Staged rollout

1. Apply the Infisical workspace so `/terraform` placeholders exist.
2. Apply the Vault workspace to generate the client authentication password and
   Salamander obfuscation password at `secret/data/hysteria/runtime`.
3. Run `ansible/playbooks/host.yml --tags sysctl` to configure kernel UDP socket
   buffers (`net.core.rmem_max` / `wmem_max`) and
   `net.ipv4.ip_unprivileged_port_start = 443` (`/etc/sysctl.d/60-vpn-network.conf`).
4. Set `hysteria_acme_token_enabled = true` and `vpn_dns_enabled = true` in
   `terraform/live/interserver-run4w4y/cloudflare/terragrunt.hcl` and apply the
   Cloudflare workspace to publish the DNS-only `sync.<domain>` `A` record.
5. Set `hysteria_job_enabled = true` in
   `terraform/live/interserver-run4w4y/nomad/terragrunt.hcl` and apply the
   Nomad workspace.
6. Wait for the `hysteria` job allocation and Consul `hysteria-https` check on
   `127.0.0.1:8443` to pass, confirming ACME issuance and server startup.

## Verification

- Check Nomad job status and logs for `hysteria`. The task must run as UID
  `65534` with no extra Linux capabilities and a read-only root filesystem.
- Verify on `host1` that `ss -tulnp | grep -E ':(443|8443)\b'` shows `hysteria`
  bound on `udp *:443` and `tcp 127.0.0.1:8443` (with `xray` on `tcp *:443`).
- Verify `sync.<domain>` resolves directly to `SERVER_IP_ADDRESS` (not a
  Cloudflare proxy IP).
- Test authenticated TCP and UDP forwarding through `sync.<domain>:443` with
  Salamander enabled, and verify loopback, host public IP, private CIDRs, and
  `*.consul` targets are rejected by the ACL.
- Send an unauthenticated plain QUIC UDP datagram to `UDP/443` and confirm it
  is silently dropped.

## Clash / Mihomo client profile

Neither password is committed to this repository. Retrieve them from the Vault
workspace:

```sh
cd terraform/live/interserver-run4w4y/vault
terragrunt output -raw hysteria_client_password
terragrunt output -raw hysteria_obfs_password
```

Add the following node to Clash Verge / Mihomo, replacing the example domain
with `sync.<domain>` and inserting both retrieved passwords:

```yaml
proxies:
  - name: HY2-US
    type: hysteria2
    server: sync.example.com
    port: 443
    password: REPLACE_AUTH_PASSWORD_FROM_VAULT
    obfs: salamander
    obfs-password: REPLACE_OBFS_PASSWORD_FROM_VAULT
    udp: true
    sni: sync.example.com
    skip-cert-verify: false
```

Add `HY2` to your proxy group as needed.

## Rollback

Set `enabled = false` in
`terraform/live/interserver-run4w4y/nomad/jobs/hysteria.hcl` and apply the Nomad
workspace. This removes the allocation while preserving the ACME volume and
Vault secrets.
