variable "image" {
  description = "Pinned official Xray-core image reference, including sha256 digest."
  type        = string

  validation {
    condition     = can(regex("^ghcr\\.io/xtls/xray-core:[0-9]+\\.[0-9]+\\.[0-9]+@sha256:[0-9a-f]{64}$", var.image))
    error_message = "image must pin an official ghcr.io/xtls/xray-core release tag to an exact sha256 digest."
  }
}

variable "cpu" {
  description = "CPU reservation in MHz for the Xray server."
  type        = number
}

variable "memory" {
  description = "Soft memory reservation in MiB for the Xray server."
  type        = number
}

variable "memory_max" {
  description = "Hard memory limit in MiB for the Xray server."
  type        = number
}

variable "port" {
  description = "Host TCP port bound by the Xray VLESS-REALITY inbound."
  type        = number

  validation {
    condition     = var.port == floor(var.port) && var.port >= 443 && var.port <= 65535
    error_message = "port must be an integer between 443 and 65535."
  }
}

variable "target_host" {
  description = "TLS 1.3 + HTTP/2 camouflage target hostname used by REALITY fallback."
  type        = string

  validation {
    condition = (
      length(trimspace(var.target_host)) > 3 &&
      can(regex("^[A-Za-z0-9][A-Za-z0-9.-]*[A-Za-z0-9]$", var.target_host)) &&
      strcontains(var.target_host, ".")
    )
    error_message = "target_host must be a fully qualified DNS name."
  }
}

variable "target_port" {
  description = "TLS port of the REALITY camouflage target."
  type        = number
  default     = 443

  validation {
    condition     = var.target_port == floor(var.target_port) && var.target_port >= 1 && var.target_port <= 65535
    error_message = "target_port must be a valid TCP port."
  }
}

variable "server_names" {
  description = "Allowed REALITY client SNI hostnames."
  type        = list(string)

  validation {
    condition = (
      length(var.server_names) > 0 &&
      alltrue([
        for name in var.server_names :
        length(trimspace(name)) > 3 &&
        can(regex("^[A-Za-z0-9][A-Za-z0-9.-]*[A-Za-z0-9]$", name)) &&
        strcontains(name, ".")
      ])
    )
    error_message = "server_names must contain one or more fully qualified DNS names."
  }
}

variable "min_client_ver" {
  description = "Minimum Xray REALITY client version accepted by the server (set to 1.8.2 for Mihomo/Clash Verge compatibility)."
  type        = string
  default     = "1.8.2"

  validation {
    condition     = var.min_client_ver == "" || can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.min_client_ver))
    error_message = "min_client_ver must be empty or a semver-like x.y.z string."
  }
}

variable "group_count" {
  description = "Number of Xray allocations. The live single-node deployment uses one."
  type        = number
}

resource "nomad_job" "xray_job" {
  jobspec = templatefile("${path.module}/template.hcl.tftpl", {
    image          = var.image
    cpu            = var.cpu
    memory         = var.memory
    memory_max     = var.memory_max
    port           = var.port
    target         = jsonencode("${var.target_host}:${var.target_port}")
    server_names   = jsonencode(var.server_names)
    min_client_ver = jsonencode(var.min_client_ver)
    count          = var.group_count
  })
}
