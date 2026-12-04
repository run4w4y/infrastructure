# ente postgres role / user

resource "postgresql_role" "ente" {
  name            = "ente"
  login           = true
  password        = random_password.ente_postgres.result
  superuser       = false
  create_database = false
  create_role     = false
  inherit         = true
  replication     = false
}

# grant connect to the ente database

resource "postgresql_grant" "ente_connect" {
  database    = postgresql_database.ente.name
  role        = postgresql_role.ente.name
  object_type = "database"
  privileges  = ["CONNECT"]
}

# grant public schema usage

resource "postgresql_grant" "ente_schema_usage" {
  database    = postgresql_database.ente.name
  schema      = "public"
  role        = postgresql_role.ente.name
  object_type = "schema"
  privileges  = ["USAGE"]
}

# grant access to any existing tables in the public schema

resource "postgresql_grant" "ente_tables" {
  database    = postgresql_database.ente.name
  schema      = "public"
  role        = postgresql_role.ente.name
  object_type = "table"
  privileges  = ["ALL"]
}

# CV application registry role and grants. The application role owns its
# database and creates all tables through the checked-in migration history.

resource "postgresql_role" "cv_registry" {
  name            = "cv_registry"
  login           = true
  password        = random_password.cv_registry_postgres.result
  superuser       = false
  create_database = false
  create_role     = false
  inherit         = true
  replication     = false
}

resource "postgresql_grant" "cv_registry_connect" {
  database    = postgresql_database.cv_registry.name
  role        = postgresql_role.cv_registry.name
  object_type = "database"
  # Drizzle owns its migration journal schema in this dedicated database.
  # Managing the database ACL with CONNECT alone revokes the owner's implicit
  # CREATE privilege, so keep the schema-owning application role explicit.
  privileges = ["CONNECT", "CREATE"]
}

resource "postgresql_grant" "cv_registry_schema" {
  database    = postgresql_database.cv_registry.name
  schema      = "public"
  role        = postgresql_role.cv_registry.name
  object_type = "schema"
  privileges  = ["USAGE", "CREATE"]
}

# Read-only PostgreSQL backup role using the built-in pg_read_all_data role
# (covers SELECT on all tables/views/sequences and USAGE on all schemas) plus
# explicit database CONNECT grants, avoiding superuser credentials in backups.

resource "postgresql_role" "backup" {
  name            = "backup"
  login           = true
  password        = random_password.backup_postgres.result
  superuser       = false
  create_database = false
  create_role     = false
  inherit         = true
  replication     = false
  roles           = ["pg_read_all_data"]
}

resource "postgresql_grant" "backup_ente_connect" {
  database    = postgresql_database.ente.name
  role        = postgresql_role.backup.name
  object_type = "database"
  privileges  = ["CONNECT"]
}

resource "postgresql_grant" "backup_cv_registry_connect" {
  database    = postgresql_database.cv_registry.name
  role        = postgresql_role.backup.name
  object_type = "database"
  privileges  = ["CONNECT"]
}
