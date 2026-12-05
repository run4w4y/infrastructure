variable "job_name" {
  description = "Nomad job name."
  type        = string
  default     = "paseo-relay"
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
  default     = "run4w4y/paseo-relay"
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

variable "primary_domain" {
  description = "Primary domain used to derive <subdomain>.<primary_domain> when hostnames is empty."
  type        = string
  default     = ""
}

variable "hostnames" {
  description = "Explicit public hostnames routed to the Paseo relay by Traefik (defaults to [<subdomain>.<primary_domain>])."
  type        = list(string)
  default     = []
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
