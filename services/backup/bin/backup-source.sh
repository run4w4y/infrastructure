#!/bin/sh
set -eu

log() {
  printf '%s [backup-source] %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*" >&2
}

if [ "$#" -lt 1 ]; then
  log "usage: backup-source <postgres <db_name> | consul-snapshot>"
  exit 2
fi

kind="$1"
shift

case "$kind" in
  postgres)
    if [ "$#" -ne 1 ] || [ -z "$1" ]; then
      log "usage: backup-source postgres <db_name>"
      exit 2
    fi
    db_name="$1"
    pg_env_file="${PG_ENV_FILE:-/secrets/postgres.env}"
    if [ -r "$pg_env_file" ]; then
      set -a
      # shellcheck disable=SC1090
      . "$pg_env_file"
      set +a
    fi
    : "${PGHOST:?PGHOST must be set}"
    : "${PGPORT:?PGPORT must be set}"
    : "${PGUSER:?PGUSER must be set}"
    : "${PGPASSWORD:?PGPASSWORD must be set}"
    export PGHOST PGPORT PGUSER PGPASSWORD
    exec pg_dump \
      --format=custom \
      --compress=0 \
      --no-password \
      --dbname="$db_name"
    ;;

  consul-snapshot)
    consul_addr="${CONSUL_HTTPS_ADDR:-https://consul.service.consul:8501}"
    consul_addr="${consul_addr%/}"
    ca_file="${CLUSTER_CA_FILE:-/local/cluster-ca.pem}"
    auth_method="${CONSUL_AUTH_METHOD:-nomad-workloads}"
    jwt_file="${CONSUL_JWT_FILE:-/secrets/nomad_consul_backup.jwt}"

    curl_ca_args=""
    if [ -r "$ca_file" ]; then
      curl_ca_args="$ca_file"
    else
      log "cluster CA file not readable at ${ca_file}"
      exit 1
    fi

    token=""
    ephemeral_token="false"

    cleanup() {
      if [ "$ephemeral_token" = "true" ] && [ -n "$token" ]; then
        curl --silent --show-error --max-time 15 \
          --cacert "$curl_ca_args" \
          -X POST \
          -H "X-Consul-Token: ${token}" \
          "${consul_addr}/v1/acl/logout" >/dev/null 2>&1 || true
      fi
    }
    trap cleanup EXIT INT TERM

    if [ -n "${CONSUL_HTTP_TOKEN:-}" ]; then
      token="$CONSUL_HTTP_TOKEN"
    else
      jwt="${NOMAD_TOKEN_consul_backup:-}"
      if [ -z "$jwt" ] && [ -r "$jwt_file" ]; then
        jwt="$(cat "$jwt_file")"
      fi
      if [ -z "$jwt" ]; then
        log "no Consul workload identity JWT found in NOMAD_TOKEN_consul_backup or ${jwt_file}"
        exit 1
      fi

      login_payload="$(jq -nc --arg method "$auth_method" --arg jwt "$jwt" \
        '{AuthMethod: $method, BearerToken: $jwt}')"
      login_resp="$(curl --silent --show-error --fail --max-time 30 \
        --cacert "$curl_ca_args" \
        -X POST \
        -H 'Content-Type: application/json' \
        --data "$login_payload" \
        "${consul_addr}/v1/acl/login")"
      token="$(printf '%s' "$login_resp" | jq -er '.SecretID')"
      ephemeral_token="true"
    fi

    curl --silent --show-error --fail \
      --connect-timeout 15 \
      --cacert "$curl_ca_args" \
      -H "X-Consul-Token: ${token}" \
      "${consul_addr}/v1/snapshot"
    ;;

  *)
    log "unknown source kind: ${kind}"
    exit 2
    ;;
esac
