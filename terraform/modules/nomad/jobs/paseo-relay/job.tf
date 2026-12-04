variable "image" {
  description = "Pinned Paseo relay container image reference (either local sha256 ID during transition or GHCR digest reference)."
  type        = string

  validation {
    condition = (
      can(regex("^sha256:[0-9a-f]{64}$", var.image)) ||
      can(regex("^ghcr\\.io/[^/]+/paseo-relay:[^@]+@sha256:[0-9a-f]{64}$", var.image))
    )
    error_message = "image must be a sha256 image ID or a digest-pinned ghcr.io/.../paseo-relay reference."
  }
}

variable "hostnames" {
  description = "Public hostnames routed to the Paseo relay by Traefik."
  type        = list(string)

  validation {
    condition     = length(var.hostnames) > 0 && alltrue([for h in var.hostnames : length(trimspace(h)) > 0])
    error_message = "hostnames must contain at least one non-empty hostname."
  }
}

variable "subdomain" {
  description = "Primary Traefik subdomain tag for the Paseo relay."
  type        = string
  default     = "paseo"
}

variable "source_revision" {
  description = "Pinned upstream paseo-relay source revision recorded in Nomad job metadata."
  type        = string
  default     = "51960c8a6f0b885dc26a090a967728ea086c801e"
}

variable "docker_auth_username" {
  description = "Optional GHCR username when pulling a private paseo-relay image."
  type        = string
  default     = ""
}

variable "docker_auth_password" {
  description = "Optional GHCR token when pulling a private paseo-relay image."
  type        = string
  sensitive   = true
  default     = ""
}

locals {
  use_docker_auth = startswith(var.image, "ghcr.io/") && nonsensitive(var.docker_auth_password) != ""
}

resource "nomad_job" "paseo_relay" {
  detach = true
  jobspec = templatefile("${path.module}/template.hcl.tftpl", {
    image                = var.image
    subdomain            = var.subdomain
    host_rule            = join(" || ", [for h in var.hostnames : "Host(`${h}`)"])
    source_revision      = var.source_revision
    docker_auth_username = local.use_docker_auth ? var.docker_auth_username : ""
    docker_auth_password = local.use_docker_auth ? var.docker_auth_password : ""
  })
}
