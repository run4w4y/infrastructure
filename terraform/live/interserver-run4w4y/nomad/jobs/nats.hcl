locals {
  config = {
    cpu                  = 50
    memory               = 128
    client_port          = 4222
    monitoring_port      = 8222
    count                = 0
    jetstream_max_memory = "64MB"
    jetstream_max_file   = "1GB"
  }
}
