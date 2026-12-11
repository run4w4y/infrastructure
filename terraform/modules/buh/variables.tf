variable "buh_endpoint" {
  description = "Base HTTPS URL of the buh control plane (e.g. https://edge.example.com)."
  type        = string

  validation {
    condition     = can(regex("^https?://", trimspace(var.buh_endpoint)))
    error_message = "buh_endpoint must be an http:// or https:// URL."
  }
}

variable "primary_domain" {
  description = "Primary domain used to derive cluster-infra routing rules."
  type        = string

  validation {
    condition     = length(trimspace(var.primary_domain)) > 3 && strcontains(var.primary_domain, ".")
    error_message = "primary_domain must be a valid DNS domain name."
  }
}

variable "vault_kv_mount" {
  description = "Vault KV v2 mount holding buh control-plane secrets."
  type        = string
  default     = "secret"
}

variable "vault_kv_path" {
  description = "Vault KV v2 secret path containing buh api_token."
  type        = string
  default     = "buh/config"
}

variable "extra_rule_sets" {
  description = "Additional global headless rule sets managed via buh_rule_set."
  type = map(object({
    name                  = string
    description           = optional(string, "")
    kind                  = string
    rules_dsl             = optional(string)
    url                   = optional(string)
    format                = optional(string, "auto")
    refresh_interval_secs = optional(number, 86400)
    geo_alias_kind        = optional(string)
    geo_alias_tag         = optional(string)
  }))
  default = {}
}

variable "extra_bundles_json" {
  description = "Optional JSON array of private buh_rule_bundle definitions ({slug, name, description?, rules_dsl}) injected from Infisical."
  type        = string
  default     = "[]"
  sensitive   = true

  validation {
    condition = (
      trimspace(var.extra_bundles_json) == "" ||
      trimspace(var.extra_bundles_json) == "TODO_FILL_ME" ||
      try(
        alltrue([
          for b in jsondecode(var.extra_bundles_json) :
          can(tostring(b.slug)) && can(tostring(b.name)) && can(tostring(b.rules_dsl))
        ]),
        false,
      )
    )
    error_message = "extra_bundles_json must be a JSON array of {slug, name, rules_dsl, description?} objects (or empty / TODO_FILL_ME)."
  }
}

variable "node_overrides" {
  description = "Operator overrides applied on top of Nomad-discovered edge nodes (keyed by node_id)."
  type = map(object({
    enabled = optional(bool)
    code    = optional(string)
    label   = optional(string)
    address = optional(string)
    xray = optional(object({
      enabled     = optional(bool)
      port        = optional(number)
      sni         = optional(string)
      fingerprint = optional(string)
      api_addr    = optional(string)
      inbound_tag = optional(string)
    }))
    hysteria = optional(object({
      enabled  = optional(bool)
      port     = optional(number)
      sni      = optional(string)
      api_addr = optional(string)
    }))
  }))
  default = {}
}

variable "devices" {
  description = "Client devices enrolled in buh (keyed by device name)."
  type = map(object({
    enabled       = optional(bool, true)
    preset        = optional(string, "desktop")
    client_format = optional(string, "mihomo")
    node_ids      = optional(list(string), [])
    rules_dsl     = optional(string, "")
    note          = optional(string, "")
  }))
  default = {}
}
