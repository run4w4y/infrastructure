variable "job_name" {
  description = "Nomad job name (also determines Vault secret/data/<job_name>/* and Consul ACL binding)."
  type        = string
  default     = "buh"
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
  default     = "run4w4y/buh"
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
  description = "Primary domain used to derive <subdomain>.<primary_domain>."
  type        = string
  default     = ""
}

variable "subdomain" {
  description = "Neutral public subdomain exposed behind Traefik."
  type        = string
  default     = "edge"
}

variable "source_revision" {
  description = "Git commit SHA recorded in Nomad job metadata."
  type        = string
  default     = ""
}

variable "cluster_ca_host_path" {
  description = "Host path of the cluster CA certificate mounted read-only at /local/cluster-ca.pem."
  type        = string
  default     = "/usr/local/share/ca-certificates/cluster-control.crt"
}

variable "consul_dns_servers" {
  description = "DNS servers configured on the bridge network for Consul/Vault service discovery."
  type        = list(string)
  default     = ["172.26.64.1", "8.8.8.8"]
}

variable "nomad_addr" {
  description = "Nomad HTTP API endpoint used by buh for dynamic VPN node discovery."
  type        = string
  default     = "https://nomad-servers.service.consul:4646"
}

variable "nomad_namespace" {
  description = "Nomad namespace scanned for VPN jobs."
  type        = string
  default     = "default"
}

variable "nomad_xray_job" {
  description = "Nomad job name discovered as Xray VLESS-REALITY nodes."
  type        = string
  default     = "xray"
}

variable "nomad_hysteria_job" {
  description = "Nomad job name discovered as Hysteria 2 nodes."
  type        = string
  default     = "hysteria"
}

variable "cpu" {
  description = "CPU reservation in MHz."
  type        = number
  default     = 100
}

variable "memory" {
  description = "Soft memory reservation in MiB."
  type        = number
  default     = 128
}

variable "memory_max" {
  description = "Hard memory limit in MiB."
  type        = number
  default     = 256
}

variable "sidecar_cpu" {
  description = "Envoy sidecar CPU reservation in MHz."
  type        = number
  default     = 25
}

variable "sidecar_memory" {
  description = "Envoy sidecar soft memory reservation in MiB."
  type        = number
  default     = 32
}

variable "sidecar_memory_max" {
  description = "Envoy sidecar hard memory limit in MiB."
  type        = number
  default     = 128
}
