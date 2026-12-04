variable "image" {
  description = "Container image reference for the Ente web applications."
  type        = string

  validation {
    condition     = can(regex("^ghcr\\.io/[^/]+/ente-web:.+$", var.image))
    error_message = "image must be a tagged or digest-pinned ghcr.io/.../ente-web reference."
  }
}

variable "gateway_image" {
  description = "Pinned Nginx image used to route the shared mesh endpoint to the five web tasks."
  type        = string
  default     = "nginx@sha256:970364228b1e4f932abc22d321932816782cca8a20b85a77552a7cfe9acfb3b5"
}

variable "primary_domain" {
  description = "Primary domain used for the five public Ente web routes."
  type        = string
}

variable "group_count" {
  type    = number
  default = 1
}

variable "cpu" {
  type    = number
  default = 20
}

variable "memory" {
  type    = number
  default = 128
}

variable "gateway_cpu" {
  type    = number
  default = 20
}

variable "gateway_memory" {
  type    = number
  default = 32
}

variable "sidecar_cpu" {}

variable "sidecar_memory" {}

variable "sidecar_memory_max" {}

locals {
  apps = [
    {
      name        = "photos"
      port        = 3000
      subdomain   = "ente"
      serve_dir   = "photos"
      health_path = "/gallery"
    },
    {
      name        = "accounts"
      port        = 3001
      subdomain   = "ente-accs"
      serve_dir   = "accounts"
      health_path = "/"
    },
    {
      name        = "auth"
      port        = 3002
      subdomain   = "ente-auth"
      serve_dir   = "auth"
      health_path = "/"
    },
    {
      name        = "cast"
      port        = 3003
      subdomain   = "ente-cast"
      serve_dir   = "cast"
      health_path = "/"
    },
    {
      name        = "albums"
      port        = 3004
      subdomain   = "ente-albums"
      serve_dir   = "photos"
      health_path = "/"
    },
  ]
}

resource "nomad_job" "ente_web" {
  jobspec = templatefile("${path.module}/template.hcl.tftpl", {
    image              = var.image
    gateway_image      = var.gateway_image
    primary_domain     = var.primary_domain
    count              = var.group_count
    cpu                = var.cpu
    memory             = var.memory
    gateway_cpu        = var.gateway_cpu
    gateway_memory     = var.gateway_memory
    sidecar_cpu        = var.sidecar_cpu
    sidecar_memory     = var.sidecar_memory
    sidecar_memory_max = var.sidecar_memory_max
    apps               = local.apps
  })
}
