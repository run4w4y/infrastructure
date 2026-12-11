variable "job_name" {
  description = "Nomad job name."
  type        = string
  default     = "backup"
}

variable "datacenters" {
  description = "Nomad datacenters eligible for placement."
  type        = list(string)
  default     = ["dc1"]
}

variable "docker_image_registry_url" {
  description = "Docker registry hostname or URL."
  type        = string
  default     = "ghcr.io"
}

variable "docker_image_name" {
  description = "Docker image repository name."
  type        = string
  default     = "run4w4y/cluster-backup"
}

variable "docker_image_tag" {
  description = "Docker image tag (may include a @sha256:... digest pin)."
  type        = string
  default     = "latest"
}

variable "docker_image_username" {
  description = "Optional registry username when pulling a private image."
  type        = string
  default     = ""
}

variable "docker_image_password" {
  description = "Optional registry password or token when pulling a private image."
  type        = string
  default     = ""
}

variable "cron" {
  description = "Nomad periodic cron schedule for cluster backups."
  type        = string
  default     = "0 3 * * *"
}

variable "time_zone" {
  description = "IANA time zone for the periodic schedule."
  type        = string
  default     = "UTC"
}

variable "snapshot_host" {
  description = "Stable logical host label recorded in rustic snapshots."
  type        = string
  default     = "interserver-run4w4y"
}

variable "remote_base_path" {
  description = "Base folder path on the Google Drive remote under which each profile repository lives."
  type        = string
  default     = "cluster-backups"
}

variable "rclone_tpslimit" {
  description = "Transactions-per-second limit passed to rclone serve restic."
  type        = number
  default     = 4
}

variable "rclone_drive_chunk_size" {
  description = "Google Drive multipart upload chunk size passed to rclone serve restic."
  type        = string
  default     = "64M"
}

variable "cluster_ca_host_path" {
  description = "Host path of the cluster CA certificate mounted read-only at /local/cluster-ca.pem."
  type        = string
  default     = "/usr/local/share/ca-certificates/cluster-control.crt"
}

variable "consul_dns_servers" {
  description = "DNS servers configured on the bridge network when Consul DNS resolution is required."
  type        = list(string)
  default     = ["172.26.64.1", "8.8.8.8"]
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
  default     = 50
}

variable "sidecar_memory" {
  description = "Soft memory reservation in MiB for the Consul Connect Envoy sidecar."
  type        = number
  default     = 64
}

variable "sidecar_memory_max" {
  description = "Hard memory limit in MiB for the Consul Connect Envoy sidecar."
  type        = number
  default     = 128
}

variable "profiles" {
  description = "Ordered list of rustic backup profiles (each maps to its own encrypted repository on Google Drive)."
  type = list(object({
    name                    = string
    remote_subpath          = string
    compression             = number
    datapack_size           = optional(string, "32 MiB")
    treepack_size           = optional(string, "4 MiB")
    keep_daily              = number
    keep_weekly             = number
    keep_monthly            = number
    include_consul_snapshot = optional(bool, false)
    postgres_databases      = optional(list(string), [])
    rustfs_buckets          = optional(list(string), [])
    check_read_data_subset  = optional(string, "1%")
  }))
}
