locals {
  config = {
    cpu             = 400
    memory          = 1024
    port            = 5432
    count           = 1
    max_connections = 30
    db_name         = "default_db"
  }
}
