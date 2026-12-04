variable "image" {
  description = "Digest-pinned cluster-backup container image reference."
  type        = string

  validation {
    condition     = can(regex("^ghcr\\.io/[^/]+/cluster-backup:[^@]+@sha256:[0-9a-f]{64}$", var.image))
    error_message = "image must pin a ghcr.io/.../cluster-backup tag to an exact sha256 digest."
  }
}

variable "docker_auth_username" {
  description = "Optional registry username when pulling a private GHCR image."
  type        = string
  default     = ""
}

variable "docker_auth_password" {
  description = "Optional registry token when pulling a private GHCR image."
  type        = string
  sensitive   = true
  default     = ""
}

variable "cron" {
  description = "Nomad periodic cron schedule for cluster backups."
  type        = string
  default     = "0 3 * * *"

  validation {
    condition     = length(trimspace(var.cron)) > 0
    error_message = "cron must be a non-empty Nomad periodic cron expression."
  }
}

variable "time_zone" {
  description = "IANA time zone for the periodic schedule."
  type        = string
  default     = "UTC"
}

variable "snapshot_host" {
  description = "Stable logical host label recorded in rustic snapshots so parent matching and forget grouping remain consistent across ephemeral allocations."
  type        = string
  default     = "interserver-run4w4y"

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9._-]*$", var.snapshot_host))
    error_message = "snapshot_host must be a valid hostname-like identifier."
  }
}

variable "remote_base_path" {
  description = "Base folder path on the Google Drive remote under which each profile repository lives."
  type        = string
  default     = "cluster-backups"

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9._/-]*[A-Za-z0-9]$", var.remote_base_path)) && !strcontains(var.remote_base_path, "..")
    error_message = "remote_base_path must be a clean relative remote path."
  }
}

variable "rclone_tpslimit" {
  description = "Transactions-per-second limit passed to rclone serve restic for Google Drive API friendliness."
  type        = number
  default     = 4

  validation {
    condition     = var.rclone_tpslimit >= 1 && var.rclone_tpslimit <= 20
    error_message = "rclone_tpslimit must be between 1 and 20."
  }
}

variable "rclone_drive_chunk_size" {
  description = "Google Drive multipart upload chunk size passed to rclone serve restic."
  type        = string
  default     = "64M"

  validation {
    condition     = can(regex("^[0-9]+[KMG]$", var.rclone_drive_chunk_size))
    error_message = "rclone_drive_chunk_size must be an rclone size suffix such as 32M or 64M."
  }
}

variable "cluster_ca_pem" {
  description = "Public cluster CA PEM used to verify HTTPS connections to Consul."
  type        = string
}

variable "cpu" {
  description = "CPU reservation in MHz for the backup task."
  type        = number
  default     = 300
}

variable "memory" {
  description = "Soft memory reservation in MiB for the backup task."
  type        = number
  default     = 256
}

variable "memory_max" {
  description = "Hard memory limit in MiB for the backup task."
  type        = number
  default     = 768
}

variable "ephemeral_disk_mb" {
  description = "Ephemeral disk allocation in MiB for rustic's local metadata cache."
  type        = number
  default     = 512
}

variable "sidecar_cpu" {
  description = "CPU reservation in MHz for the Consul Connect Envoy sidecar."
  type        = number
}

variable "sidecar_memory" {
  description = "Soft memory reservation in MiB for the Consul Connect Envoy sidecar."
  type        = number
}

variable "sidecar_memory_max" {
  description = "Hard memory limit in MiB for the Consul Connect Envoy sidecar."
  type        = number
}

variable "profiles" {
  description = "Named rustic backup profiles (each maps to its own encrypted repository on Google Drive)."
  type = map(object({
    order                   = optional(number, 50)
    remote_subpath          = string
    compression             = number
    datapack_size           = optional(string, "32 MiB")
    treepack_size           = optional(string, "4 MiB")
    keep_daily              = number
    keep_weekly             = number
    keep_monthly            = number
    include_consul_snapshot = optional(bool, false)
    postgres_databases      = optional(list(string), [])
    minio_buckets           = optional(list(string), [])
    check_read_data_subset  = optional(string, "1%")
  }))

  validation {
    condition = (
      length(var.profiles) > 0 &&
      alltrue([
        for name, p in var.profiles :
        can(regex("^[a-z0-9][a-z0-9-]*$", name)) &&
        can(regex("^[A-Za-z0-9][A-Za-z0-9._-]*$", p.remote_subpath)) &&
        p.compression >= -7 && p.compression <= 22 &&
        p.keep_daily >= 1 && p.keep_weekly >= 0 && p.keep_monthly >= 0 &&
        (p.include_consul_snapshot || length(p.postgres_databases) > 0 || length(p.minio_buckets) > 0) &&
        alltrue([for db in p.postgres_databases : can(regex("^[A-Za-z0-9_]+$", db))]) &&
        alltrue([for b in p.minio_buckets : can(regex("^[a-z0-9][a-z0-9.-]*[a-z0-9]$", b))])
      ])
    )
    error_message = "profiles must contain valid profile names, safe database/bucket identifiers, compression in [-7, 22], and at least one source per profile."
  }
}

locals {
  ordered_profile_names = [
    for entry in sort([
      for name, p in var.profiles : format("%04d:%s", p.order, name)
    ]) : split(":", entry)[1]
  ]

  needs_postgres = anytrue([
    for _, p in var.profiles : length(p.postgres_databases) > 0
  ])

  needs_minio = anytrue([
    for _, p in var.profiles : length(p.minio_buckets) > 0
  ])

  needs_consul_snapshot = anytrue([
    for _, p in var.profiles : p.include_consul_snapshot
  ])

  profiles_manifest = [
    for name in local.ordered_profile_names : {
      name                   = name
      config                 = "/secrets/profiles/${name}.toml"
      remote                 = "gdrive:${var.remote_base_path}/${var.profiles[name].remote_subpath}"
      check_read_data_subset = var.profiles[name].check_read_data_subset
    }
  ]
}

resource "nomad_job" "backup_job" {
  detach = true
  jobspec = templatefile("${path.module}/template.hcl.tftpl", {
    image                   = var.image
    docker_auth_username    = var.docker_auth_username
    docker_auth_password    = var.docker_auth_password
    cron                    = var.cron
    time_zone               = var.time_zone
    snapshot_host           = var.snapshot_host
    remote_base_path        = var.remote_base_path
    rclone_tpslimit         = var.rclone_tpslimit
    rclone_drive_chunk_size = var.rclone_drive_chunk_size
    cluster_ca_pem          = var.cluster_ca_pem
    cpu                     = var.cpu
    memory                  = var.memory
    memory_max              = var.memory_max
    ephemeral_disk_mb       = var.ephemeral_disk_mb
    sidecar_cpu             = var.sidecar_cpu
    sidecar_memory          = var.sidecar_memory
    sidecar_memory_max      = var.sidecar_memory_max
    profiles                = var.profiles
    ordered_profile_names   = local.ordered_profile_names
    profiles_manifest_json  = jsonencode(local.profiles_manifest)
    needs_postgres          = local.needs_postgres
    needs_minio             = local.needs_minio
    needs_consul_snapshot   = local.needs_consul_snapshot
  })
}
