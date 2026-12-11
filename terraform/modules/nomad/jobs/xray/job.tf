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

variable "enable_mldsa65" {
  description = "Enable ML-DSA-65 post-quantum certificate signing in REALITY. Requires a camouflage target whose TLS certificate handshake exceeds 3,500 bytes (Cloudflare ECDSA certs are too small)."
  type        = bool
  default     = false
}

variable "api_port" {
  description = "Internal Nomad bridge TCP port bound by Xray's HandlerService gRPC API (exposed via Consul Connect xray-api)."
  type        = number
  default     = 28085

  validation {
    condition     = var.api_port == floor(var.api_port) && var.api_port >= 20000 && var.api_port <= 32000
    error_message = "api_port must be an integer inside the firewalled internal port range 20000..32000."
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

resource "nomad_job" "xray_job" {
  jobspec = templatefile("${path.module}/template.hcl.tftpl", {
    image              = var.image
    cpu                = var.cpu
    memory             = var.memory
    memory_max         = var.memory_max
    port               = var.port
    api_port           = var.api_port
    target             = jsonencode("${var.target_host}:${var.target_port}")
    primary_sni        = var.server_names[0]
    server_names       = jsonencode(var.server_names)
    min_client_ver     = jsonencode(var.min_client_ver)
    enable_mldsa65     = var.enable_mldsa65
    sidecar_cpu        = var.sidecar_cpu
    sidecar_memory     = var.sidecar_memory
    sidecar_memory_max = var.sidecar_memory_max
  })
}
