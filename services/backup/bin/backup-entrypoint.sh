#!/bin/sh
set -eu

log() {
  printf '%s [backup] %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*" >&2
}

manifest="${BACKUP_PROFILES_MANIFEST:-/local/profiles.json}"
rclone_config="${RCLONE_CONFIG:-/secrets/rclone.conf}"
auto_init="${BACKUP_AUTO_INIT:-true}"
prune_enabled="${BACKUP_PRUNE_ENABLED:-true}"
check_metadata="${BACKUP_CHECK_METADATA:-true}"

if [ -n "${RUSTIC_CACHE_DIR:-}" ]; then
  mkdir -p "$RUSTIC_CACHE_DIR"
fi

if [ ! -r "$manifest" ]; then
  log "profiles manifest not readable at ${manifest}"
  exit 1
fi

profile_count="$(jq -r 'length' "$manifest")"
if [ "$profile_count" -eq 0 ]; then
  log "profiles manifest ${manifest} contains zero profiles"
  exit 1
fi

ensure_repo_initialized() {
  profile_name="$1"
  config_path="$2"
  remote_spec="$3"

  case "$remote_spec" in
    /*)
      mkdir -p "$remote_spec" || return 1
      if [ ! -f "${remote_spec}/config" ]; then
        if [ "$auto_init" != "true" ]; then
          log "profile=${profile_name} local repository missing at ${remote_spec} and BACKUP_AUTO_INIT!=true"
          return 1
        fi
        log "profile=${profile_name} initializing new local repository at ${remote_spec}"
        rustic -P "$config_path" init || return 1
      fi
      ;;
    *)
      if [ ! -r "$rclone_config" ]; then
        log "profile=${profile_name} rclone config not readable at ${rclone_config}"
        return 1
      fi
      rclone mkdir --config "$rclone_config" "$remote_spec" || return 1
      existing_cfg="$(rclone lsf --config "$rclone_config" "$remote_spec" --files-only --include "config")" || return 1
      if [ -z "$existing_cfg" ]; then
        if [ "$auto_init" != "true" ]; then
          log "profile=${profile_name} remote repository missing at ${remote_spec} and BACKUP_AUTO_INIT!=true"
          return 1
        fi
        log "profile=${profile_name} initializing new repository at ${remote_spec}"
        rustic -P "$config_path" init || return 1
      fi
      ;;
  esac
}

run_profile() {
  profile_name="$1"
  config_path="$2"
  remote_spec="$3"
  check_subset="$4"

  if [ ! -r "$config_path" ]; then
    log "profile=${profile_name} config not readable at ${config_path}"
    return 1
  fi

  log "profile=${profile_name} starting (remote=${remote_spec})"
  ensure_repo_initialized "$profile_name" "$config_path" "$remote_spec" || return 1

  log "profile=${profile_name} running rustic backup"
  rustic -P "$config_path" backup || return 1

  if [ "$prune_enabled" = "true" ]; then
    log "profile=${profile_name} running rustic forget (retention + prune)"
    rustic -P "$config_path" forget || return 1
  fi

  if [ -n "$check_subset" ]; then
    log "profile=${profile_name} running rustic check --read-data --read-data-subset=${check_subset}"
    rustic -P "$config_path" check --read-data --read-data-subset="$check_subset" || return 1
  elif [ "$check_metadata" = "true" ]; then
    log "profile=${profile_name} running rustic check (metadata)"
    rustic -P "$config_path" check || return 1
  fi

  log "profile=${profile_name} completed"
}

failed_profiles=""
idx=0
while [ "$idx" -lt "$profile_count" ]; do
  name="$(jq -r ".[$idx].name" "$manifest")"
  config="$(jq -r ".[$idx].config" "$manifest")"
  remote="$(jq -r ".[$idx].remote" "$manifest")"
  subset="$(jq -r ".[$idx].check_read_data_subset // \"\"" "$manifest")"

  if ! run_profile "$name" "$config" "$remote" "$subset"; then
    log "profile=${name} FAILED"
    failed_profiles="${failed_profiles} ${name}"
  fi

  idx=$((idx + 1))
done

if [ -n "$failed_profiles" ]; then
  log "backup run finished with failures:${failed_profiles}"
  exit 1
fi

log "all ${profile_count} backup profile(s) succeeded"
