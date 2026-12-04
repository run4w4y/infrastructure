# read the postgres root user credentials from the vault

data "vault_kv_secret_v2" "postgres_secret" {
  mount = "secret"
  name  = "postgres/root-credentials"
}

# create the ente user credentials

resource "random_password" "ente_postgres" {
  length  = 32
  special = false
}

resource "vault_kv_secret_v2" "ente_postgres_secret" {
  mount = "secret"
  name  = "ente/postgres-credentials"
  data_json = jsonencode({
    username = postgresql_role.ente.name
    password = random_password.ente_postgres.result
    database = postgresql_database.ente.name
  })
}

# CV application registry credentials

resource "random_password" "cv_registry_postgres" {
  length  = 32
  special = false
}

resource "vault_kv_secret_v2" "cv_registry_postgres_secret" {
  mount = "secret"
  name  = "cv-registry/postgres-credentials"
  data_json = jsonencode({
    username = postgresql_role.cv_registry.name
    password = random_password.cv_registry_postgres.result
    database = postgresql_database.cv_registry.name
  })
}

# Read-only cluster backup credentials

resource "random_password" "backup_postgres" {
  length  = 32
  special = false
}

resource "vault_kv_secret_v2" "backup_postgres_credentials" {
  mount = "secret"
  name  = "backup/postgres"
  data_json = jsonencode({
    username  = postgresql_role.backup.name
    password  = random_password.backup_postgres.result
    databases = [postgresql_database.ente.name, postgresql_database.cv_registry.name]
  })
}
