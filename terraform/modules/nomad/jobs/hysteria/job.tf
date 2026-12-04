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

variable "hostname" {
  description = "Public DNS name covered by the Hysteria ACME certificate."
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

variable "acme_email" {
  description = "Contact email used for ACME certificate issuance and renewal."
  type        = string

  validation {
    condition     = can(regex("^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$", var.acme_email))
    error_message = "acme_email must be a valid email address."
  }
}

variable "group_count" {
  description = "Number of Hysteria allocations. The live single-node deployment uses one."
  type        = number
}

variable "volume_source" {
  description = "Nomad dynamic host volume that preserves the ACME account and certificates."
  type        = string
}

resource "nomad_job" "hysteria_job" {
  jobspec = templatefile("${path.module}/template.hcl.tftpl", {
    image         = var.image
    cpu           = var.cpu
    memory        = var.memory
    memory_max    = var.memory_max
    port          = var.port
    health_port   = var.health_port
    hostname      = jsonencode(var.hostname)
    acme_email    = jsonencode(var.acme_email)
    count         = var.group_count
    volume_source = var.volume_source
  })
}
