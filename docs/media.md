# Durable media for direct video playback

The `media` RustFS bucket stores MP4 files without a lifecycle expiration rule
(`prevent_destroy = true`). The separate `share` bucket retains its seven-day
expiration policy.

Playback URLs have the form:

```text
https://media.<domain>/<filename>.mp4?key=<playback_key>
```

`playback_key` is a shared bearer credential that does not expire automatically.
Only flat filenames matching `^[A-Za-z0-9][A-Za-z0-9._-]*\.mp4$` are served.
Requests accept `GET` and `HEAD`, preserving HTTP `Range` requests for seeking,
without requiring cookies or custom player headers.

## Access control

`terraform/modules/vault/secrets.tf` generates two independent secrets in
`secret/data/traefik/media-access`:

- `playback_key` — 16-character URL-safe key checked by Traefik.
- `origin_key` — 64-character secret injected by Traefik as the upstream
  `Referer` header after `playback_key` matches.

The RustFS bucket policy permits only `s3:GetObject` on `*.mp4` objects when the
exact `origin_key` header is present. Direct anonymous requests to the S3
endpoint are rejected, and anonymous listing, uploads, and deletion are not
granted.

Invalid playback requests are routed to an inaccessible sentinel object with
`Authorization` and `Referer` stripped, returning an S3 access error. Responses
set `Cache-Control: private, no-store`, `Referrer-Policy: no-referrer`, and
`X-Content-Type-Options: nosniff`. Traefik disables access logging on media
routes and runs at `INFO` log level so bearer credentials are not logged.

## Uploading files

Authenticate with RustFS credentials (for example via `rc`, `rclone`, or `mc` configured with
S3v4 and path-style addressing, keeping credentials out of shell history).

Upload MP4 files with `Content-Type: video/mp4` and
`Cache-Control: private, no-store`. Use multipart uploads for large files going
through Cloudflare, or upload over a temporary loopback SSH tunnel to Traefik's
internal listener to bypass Cloudflare upload size limits. Verify object size
and HTTP `Range` responses after upload.

## Deployment & key rotation

Apply changes in order: `vault` -> `rustfs` -> `nomad` (Traefik).

- **Revoke existing playback URLs:** replace only
  `random_password.media_playback_key` and apply `vault`. Nomad rerenders the
  Traefik dynamic config and restarts Traefik.
- **Rotate the origin secret:** replace `random_password.media_origin_key`,
  apply `vault`, and then apply `rustfs` so the bucket policy matches (playback
  is briefly interrupted until both match).

Neither rotation deletes objects in the `media` bucket.
