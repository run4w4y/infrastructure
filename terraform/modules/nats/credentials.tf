# Read the NATS root identity created by the Vault foundation, provision client
# identities, and publish one server-only authorization record containing
# password hashes. Plaintext client credentials are stored exactly once under
# the owning Nomad job path.

data "vault_kv_secret_v2" "root_credentials" {
  mount = "secret"
  name  = "nats/root-credentials"
}

variable "clients" {
  description = "NATS client identities and their publish and subscribe permissions."
  type = map(object({
    secret_path = string
    username    = string
    permissions = object({
      publish   = list(string)
      subscribe = list(string)
    })
  }))
  default = {}
}

resource "random_password" "client" {
  for_each = var.clients

  length  = 32
  special = false
}

resource "vault_kv_secret_v2" "client" {
  for_each = var.clients

  mount = "secret"
  name  = each.value.secret_path
  data_json = jsonencode({
    username = each.value.username
    password = random_password.client[each.key].result
  })
}

resource "vault_kv_secret_v2" "server_authorization" {
  mount = "secret"
  name  = "nats/server-authorization"
  data_json = jsonencode({
    # Terraform escapes `>` as `\u003e`, while the NATS configuration parser
    # accepts only a small set of backslash escapes. Preserve wildcard subjects
    # as literal `>` characters in the JSON embedded into nats.conf.
    users_json = replace(
      jsonencode(concat(
        [
          {
            user     = jsondecode(data.vault_kv_secret_v2.root_credentials.data_json).username
            password = jsondecode(data.vault_kv_secret_v2.root_credentials.data_json).password_hash
          }
        ],
        [
          for key, client in var.clients : {
            user        = client.username
            password    = random_password.client[key].bcrypt_hash
            permissions = client.permissions
          }
        ]
      )),
      "\\u003e",
      ">"
    )
  })
}
