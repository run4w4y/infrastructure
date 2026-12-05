variable "job_name" {
  description = "Nomad job name."
  type        = string
  default     = "ente-web"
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
  default     = "run4w4y/ente-web"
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

variable "gateway_image" {
  description = "Pinned Nginx image used to route the shared mesh endpoint to the five web tasks."
  type        = string
  default     = "nginx@sha256:970364228b1e4f932abc22d321932816782cca8a20b85a77552a7cfe9acfb3b5"
}

variable "primary_domain" {
  description = "Primary domain used for the five public Ente web routes."
  type        = string
}

variable "count" {
  description = "Number of task group instances."
  type        = number
  default     = 1
}

variable "cpu" {
  description = "CPU reservation in MHz for each web task."
  type        = number
  default     = 20
}

variable "memory" {
  description = "Memory reservation in MiB for each web task."
  type        = number
  default     = 128
}

variable "gateway_cpu" {
  description = "CPU reservation in MHz for the Nginx gateway task."
  type        = number
  default     = 20
}

variable "gateway_memory" {
  description = "Memory reservation in MiB for the Nginx gateway task."
  type        = number
  default     = 32
}

variable "sidecar_cpu" {
  description = "CPU reservation in MHz for the shared Consul Connect Envoy sidecar."
  type        = number
  default     = 50
}

variable "sidecar_memory" {
  description = "Soft memory reservation in MiB for the shared Consul Connect Envoy sidecar."
  type        = number
  default     = 64
}

variable "sidecar_memory_max" {
  description = "Hard memory limit in MiB for the shared Consul Connect Envoy sidecar."
  type        = number
  default     = 128
}

variable "apps" {
  description = "Ente web applications served by the task group."
  type = list(object({
    name        = string
    port        = number
    subdomain   = string
    serve_dir   = string
    health_path = string
  }))
  default = [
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
