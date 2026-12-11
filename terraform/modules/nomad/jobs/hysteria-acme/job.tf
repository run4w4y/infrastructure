variable "image" {
  description = "Pinned Alpine image reference used to run lego DNS-01 issuance and publish certs to Vault."
  type        = string
  default     = "docker.io/library/alpine:3.21@sha256:2d8a11041a92082ba21e364dec73559ce44f1de69b60fa68315f6d3774e59117"
}

variable "hostname" {
  description = "Public DNS name covered by the Hysteria TLS certificate."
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
  description = "Contact email used for Let's Encrypt ACME registration and renewal notices."
  type        = string

  validation {
    condition     = can(regex("^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$", var.acme_email))
    error_message = "acme_email must be a valid email address."
  }
}

variable "cron" {
  description = "Periodic Nomad cron expression for certificate renewal checks."
  type        = string
  default     = "0 4 * * *"
}

variable "renew_before_days" {
  description = "Renew the certificate stored in Vault when fewer than this many days remain."
  type        = number
  default     = 30
}

resource "nomad_job" "hysteria_acme_job" {
  jobspec = templatefile("${path.module}/template.hcl.tftpl", {
    image             = var.image
    hostname          = var.hostname
    acme_email        = var.acme_email
    cron              = var.cron
    renew_before_secs = var.renew_before_days * 86400
  })
}
