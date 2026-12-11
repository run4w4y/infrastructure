variable "image" {
  description = "Pinned official Hysteria image reference, including sha256 digest."
  type        = string

  validation {
    condition     = can(regex("^tobyxdd/hysteria:v2\\.[^@]+@sha256:[0-9a-f]{64}$", var.image))
    error_message = "image must pin a Hysteria v2 tag to an exact sha256 image digest."
  }
}

variable "cpu" {
  description = "CPU reservation in MHz for the Hysteria server."
  type        = number
}

variable "memory" {
  description = "Soft memory reservation in MiB for the Hysteria server."
  type        = number
}

variable "memory_max" {
  description = "Hard memory limit in MiB for the Hysteria server."
  type        = number
}

variable "port" {
  description = "Host UDP port bound by the Hysteria server."
  type        = number

  validation {
    condition     = var.port == floor(var.port) && var.port >= 443 && var.port <= 65535
    error_message = "port must be an integer between 443 and 65535."
  }
}

variable "health_port" {
  description = "Loopback TCP port bound by the Hysteria HTTPS masquerade/health listener."
  type        = number

  validation {
    condition     = var.health_port == floor(var.health_port) && var.health_port >= 1024 && var.health_port <= 65535
    error_message = "health_port must be an integer between 1024 and 65535."
  }
}

variable "traffic_stats_port" {
  description = "Internal Nomad bridge TCP port bound by the Hysteria Traffic Stats API (used by buh to query online clients and kick revoked sessions)."
  type        = number
  default     = 28087

  validation {
    condition     = var.traffic_stats_port == floor(var.traffic_stats_port) && var.traffic_stats_port >= 20000 && var.traffic_stats_port <= 32000
    error_message = "traffic_stats_port must be an integer inside the firewalled internal port range 20000..32000."
  }
}

variable "internal_auth_port" {
  description = "Local Nomad bridge TCP port forwarded through Consul Connect to buh-hy2-auth."
  type        = number
  default     = 28086

  validation {
    condition     = var.internal_auth_port == floor(var.internal_auth_port) && var.internal_auth_port >= 20000 && var.internal_auth_port <= 32000
    error_message = "internal_auth_port must be an integer inside the firewalled internal port range 20000..32000."
  }
}

variable "hostname" {
  description = "Public DNS name covered by the Vault-managed Hysteria TLS certificate."
  type        = string

  validation {
    condition = (
      length(trimspace(var.hostname)) > 3 &&
      can(regex("^[A-Za-z0-9][A-Za-z0-9.-]*[A-Za-z0-9]$", var.hostname)) &&
      strcontains(var.hostname, ".")
    )
    error_message = "hostname must be a fully qualified DNS name."
  }
}

variable "sidecar_cpu" {
  description = "Envoy sidecar CPU reservation in MHz."
  type        = number
}

variable "sidecar_memory" {
  description = "Envoy sidecar soft memory reservation in MiB."
  type        = number
}

variable "sidecar_memory_max" {
  description = "Envoy sidecar hard memory limit in MiB."
  type        = number
}

resource "nomad_job" "hysteria_job" {
  jobspec = templatefile("${path.module}/template.hcl.tftpl", {
    image              = var.image
    cpu                = var.cpu
    memory             = var.memory
    memory_max         = var.memory_max
    port               = var.port
    health_port        = var.health_port
    traffic_stats_port = var.traffic_stats_port
    internal_auth_port = var.internal_auth_port
    hostname_raw       = var.hostname
    hostname           = jsonencode(var.hostname)
    sidecar_cpu        = var.sidecar_cpu
    sidecar_memory     = var.sidecar_memory
    sidecar_memory_max = var.sidecar_memory_max
  })
}
