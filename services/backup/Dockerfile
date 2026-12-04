FROM docker.io/library/alpine:3.21@sha256:2d8a11041a92082ba21e364dec73559ce44f1de69b60fa68315f6d3774e59117

ARG PINNED_RUSTIC_VERSION=0.12.0
ARG PINNED_RUSTIC_SHA256=c7dc0772bb6e81f9acdcd7c2642c076c99455b20e3a57b2dfc1b7caee0035184
ARG PINNED_RCLONE_VERSION=1.76.0
ARG PINNED_RCLONE_SHA256=b00f00b3266c3764413afe599d3ec316f6f43b3e0ea8a0bc1d186d2133e46df7

RUN set -eux; \
    apk add --no-cache \
      ca-certificates \
      curl \
      jq \
      postgresql17-client \
      tini \
      tzdata \
      unzip; \
    tmp_dir="$(mktemp -d)"; \
    curl -fsSL \
      "https://github.com/rustic-rs/rustic/releases/download/v${PINNED_RUSTIC_VERSION}/rustic-v${PINNED_RUSTIC_VERSION}-x86_64-unknown-linux-musl.tar.gz" \
      -o "${tmp_dir}/rustic.tar.gz"; \
    echo "${PINNED_RUSTIC_SHA256}  ${tmp_dir}/rustic.tar.gz" | sha256sum -c -; \
    tar -xzf "${tmp_dir}/rustic.tar.gz" -C "${tmp_dir}"; \
    install -m 0755 "${tmp_dir}/rustic" /usr/local/bin/rustic; \
    curl -fsSL \
      "https://github.com/rclone/rclone/releases/download/v${PINNED_RCLONE_VERSION}/rclone-v${PINNED_RCLONE_VERSION}-linux-amd64.zip" \
      -o "${tmp_dir}/rclone.zip"; \
    echo "${PINNED_RCLONE_SHA256}  ${tmp_dir}/rclone.zip" | sha256sum -c -; \
    unzip -q -j "${tmp_dir}/rclone.zip" "rclone-v${PINNED_RCLONE_VERSION}-linux-amd64/rclone" -d "${tmp_dir}"; \
    install -m 0755 "${tmp_dir}/rclone" /usr/local/bin/rclone; \
    rm -rf "${tmp_dir}"; \
    apk del --no-cache unzip; \
    rustic --version; \
    rclone --version; \
    pg_dump --version

COPY bin/backup-entrypoint.sh /usr/local/bin/backup-entrypoint
COPY bin/backup-source.sh /usr/local/bin/backup-source
RUN chmod 0755 /usr/local/bin/backup-entrypoint /usr/local/bin/backup-source

ENV TZ=UTC \
    HOME=/tmp \
    TMPDIR=/tmp \
    XDG_CACHE_HOME=/tmp/cache \
    XDG_CONFIG_HOME=/tmp/config

USER 65534:65534

ENTRYPOINT ["/sbin/tini", "--", "/usr/local/bin/backup-entrypoint"]
