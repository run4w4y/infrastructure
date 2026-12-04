terraform {
  required_version = ">= 1.6.0"

  required_providers {
    infisical = { source = "Infisical/infisical", version = "0.16.24" }
    consul    = { source = "hashicorp/consul", version = "2.21.0" }
    nomad     = { source = "hashicorp/nomad", version = "~> 2.5" }
    vault     = { source = "hashicorp/vault", version = "~> 4.0" }
  }
}

variable "cluster_ca_pem" {
  description = "Public CA certificate used to verify Nomad workload identity signing-key discovery."
  type        = string
}
