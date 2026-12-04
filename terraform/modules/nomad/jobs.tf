variable "connect_sidecar" {
  description = "Default resource reservations for Consul Connect Envoy sidecars."
  type = object({
    cpu        = optional(number, 50)
    memory     = optional(number, 64)
    memory_max = optional(number, 128)
  })
  default = {}
}

variable "ghcr_pull" {
  description = "Optional GHCR pull credentials for private container images."
  type = object({
    username = optional(string, "run4w4y")
    token    = optional(string, "")
  })
  sensitive = true
  default   = {}
}

# MinIO

variable "minio" {
  description = "MinIO object storage job configuration."
  type = object({
    cpu            = optional(number, 256)
    memory         = optional(number, 1024)
    api_port       = optional(number, 9000)
    console_port   = optional(number, 9001)
    dashboard_port = optional(number, 9002)
    count          = optional(number, 1)
  })
  default = {}
}

module "minio" {
  source = "./jobs/minio"

  cpu                = var.minio.cpu
  memory             = var.minio.memory
  api_port           = var.minio.api_port
  console_port       = var.minio.console_port
  dashboard_port     = var.minio.dashboard_port
  group_count        = var.minio.count
  volume_source      = nomad_dynamic_host_volume.minio_data.name
  sidecar_cpu        = var.connect_sidecar.cpu
  sidecar_memory     = var.connect_sidecar.memory
  sidecar_memory_max = var.connect_sidecar.memory_max
}

# Cloudflared

variable "cloudflared" {
  description = "Cloudflare Tunnel connector job configuration."
  type = object({
    cpu        = optional(number, 100)
    memory     = optional(number, 128)
    account_id = string
    count      = optional(number, 1)
  })
}

module "cloudflared" {
  source = "./jobs/cloudflared"

  cpu                = var.cloudflared.cpu
  memory             = var.cloudflared.memory
  account_id         = var.cloudflared.account_id
  group_count        = var.cloudflared.count
  sidecar_cpu        = var.connect_sidecar.cpu
  sidecar_memory     = var.connect_sidecar.memory
  sidecar_memory_max = var.connect_sidecar.memory_max
}

# Traefik

variable "traefik" {
  description = "Traefik ingress router job configuration."
  type = object({
    cpu            = optional(number, 100)
    memory         = optional(number, 128)
    sidecar_memory = optional(number, 256)
    http_port      = optional(number, 8080)
    https_port     = optional(number, 8088)
    dashboard_port = optional(number, 8989)
    primary_domain = optional(string, "example.com")
    count          = optional(number, 1)
  })
  default = {}
}

module "traefik" {
  source = "./jobs/traefik"

  cpu                = var.traefik.cpu
  memory             = var.traefik.memory
  http_port          = var.traefik.http_port
  https_port         = var.traefik.https_port
  dashboard_port     = var.traefik.dashboard_port
  primary_domain     = var.traefik.primary_domain
  group_count        = var.traefik.count
  sidecar_cpu        = var.connect_sidecar.cpu
  sidecar_memory     = var.traefik.sidecar_memory
  sidecar_memory_max = max(var.traefik.sidecar_memory, var.connect_sidecar.memory_max)
}

# PostgreSQL

variable "postgres" {
  description = "PostgreSQL database job configuration."
  type = object({
    image           = optional(string, "postgres:17.5-alpine@sha256:6567bca8d7bc8c82c5922425a0baee57be8402df92bae5eacad5f01ae9544daa")
    cpu             = optional(number, 1000)
    memory          = optional(number, 512)
    port            = optional(number, 5432)
    count           = optional(number, 1)
    max_connections = optional(number, 20)
    db_name         = optional(string, "default_db")
  })
  default = {}
}

module "postgres" {
  source = "./jobs/postgres"

  image              = var.postgres.image
  cpu                = var.postgres.cpu
  memory             = var.postgres.memory
  port               = var.postgres.port
  group_count        = var.postgres.count
  max_connections    = var.postgres.max_connections
  volume_source      = nomad_dynamic_host_volume.postgres_data.name
  db_name            = var.postgres.db_name
  sidecar_cpu        = var.connect_sidecar.cpu
  sidecar_memory     = var.connect_sidecar.memory
  sidecar_memory_max = var.connect_sidecar.memory_max
}

# NATS JetStream

variable "nats" {
  description = "NATS JetStream job configuration."
  type = object({
    image                = optional(string, "nats:2.14.3-alpine@sha256:c11af972c99ae542de8925e6a7d9c533aa1eb039660420d2074beed6089b3bf0")
    cpu                  = optional(number, 50)
    memory               = optional(number, 128)
    client_port          = optional(number, 4222)
    monitoring_port      = optional(number, 8222)
    count                = optional(number, 1)
    jetstream_max_memory = optional(string, "64MB")
    jetstream_max_file   = optional(string, "1GB")
  })
  default = {}
}

module "nats" {
  source = "./jobs/nats"

  image                = var.nats.image
  cpu                  = var.nats.cpu
  memory               = var.nats.memory
  client_port          = var.nats.client_port
  monitoring_port      = var.nats.monitoring_port
  group_count          = var.nats.count
  jetstream_max_memory = var.nats.jetstream_max_memory
  jetstream_max_file   = var.nats.jetstream_max_file
  volume_source        = nomad_dynamic_host_volume.nats_data.name
  sidecar_cpu          = var.connect_sidecar.cpu
  sidecar_memory       = var.connect_sidecar.memory
  sidecar_memory_max   = var.connect_sidecar.memory_max
}

# Headless Chromium

variable "chromium" {
  description = "Headless Chromium job configuration."
  type = object({
    image      = optional(string, "chromedp/headless-shell:151.0.7922.34@sha256:88359186a9024c4de0b0245c7001e39d5609e0aa0dafab3a0914e9419f258e28")
    cpu        = optional(number, 200)
    memory     = optional(number, 512)
    memory_max = optional(number, 1024)
    port       = optional(number, 9222)
    count      = optional(number, 1)
    shm_size   = optional(number, 536870912)
  })
  default = {}
}

module "chromium" {
  source = "./jobs/chromium"

  image              = var.chromium.image
  cpu                = var.chromium.cpu
  memory             = var.chromium.memory
  memory_max         = var.chromium.memory_max
  port               = var.chromium.port
  group_count        = var.chromium.count
  shm_size           = var.chromium.shm_size
  sidecar_cpu        = var.connect_sidecar.cpu
  sidecar_memory     = var.connect_sidecar.memory
  sidecar_memory_max = var.connect_sidecar.memory_max
}

# Hysteria 2

variable "hysteria" {
  description = "Hysteria 2 VPN job configuration."
  type = object({
    enabled     = optional(bool, false)
    image       = optional(string, "tobyxdd/hysteria:v2.12.2@sha256:9725222899831fd80ca802c4f6984b5f6ad96672248a25dd7d8f781f5029f87c")
    cpu         = optional(number, 200)
    memory      = optional(number, 256)
    memory_max  = optional(number, 512)
    port        = optional(number, 443)
    health_port = optional(number, 8443)
    hostname    = optional(string, "sync.example.com")
    acme_email  = optional(string, "")
    count       = optional(number, 1)
  })
  default = {}
}

module "hysteria" {
  count  = var.hysteria.enabled ? 1 : 0
  source = "./jobs/hysteria"

  image         = var.hysteria.image
  cpu           = var.hysteria.cpu
  memory        = var.hysteria.memory
  memory_max    = var.hysteria.memory_max
  port          = var.hysteria.port
  health_port   = var.hysteria.health_port
  hostname      = var.hysteria.hostname
  acme_email    = var.hysteria.acme_email
  group_count   = var.hysteria.count
  volume_source = nomad_dynamic_host_volume.hysteria_acme.name
}

# Xray VLESS-REALITY

variable "xray" {
  description = "Xray VLESS-REALITY VPN job configuration."
  type = object({
    enabled        = optional(bool, false)
    image          = optional(string, "ghcr.io/xtls/xray-core:26.11.9@sha256:9812e382e229e9ed63fd179bf1a4e3fe244c12ff3ae4fd8128745d79c87575ab")
    cpu            = optional(number, 200)
    memory         = optional(number, 256)
    memory_max     = optional(number, 512)
    port           = optional(number, 443)
    target_host    = optional(string, "www.example.com")
    target_port    = optional(number, 443)
    server_names   = optional(list(string), ["www.example.com"])
    min_client_ver = optional(string, "1.8.2")
    count          = optional(number, 1)
  })
  default = {}
}

module "xray" {
  count  = var.xray.enabled ? 1 : 0
  source = "./jobs/xray"

  image          = var.xray.image
  cpu            = var.xray.cpu
  memory         = var.xray.memory
  memory_max     = var.xray.memory_max
  port           = var.xray.port
  target_host    = var.xray.target_host
  target_port    = var.xray.target_port
  server_names   = var.xray.server_names
  min_client_ver = var.xray.min_client_ver
  group_count    = var.xray.count
}

# Ente Museum

variable "ente_museum" {
  description = "Ente Museum API server job configuration."
  type = object({
    cpu            = optional(number, 400)
    memory         = optional(number, 1024)
    count          = optional(number, 1)
    primary_domain = string
    admin_user_id  = optional(number, 0)
  })
}

module "ente_museum" {
  source = "./jobs/ente-museum"

  cpu                = var.ente_museum.cpu
  memory             = var.ente_museum.memory
  group_count        = var.ente_museum.count
  primary_domain     = var.ente_museum.primary_domain
  admin_user_id      = var.ente_museum.admin_user_id
  sidecar_cpu        = var.connect_sidecar.cpu
  sidecar_memory     = var.connect_sidecar.memory
  sidecar_memory_max = var.connect_sidecar.memory_max
}

# Ente Web

variable "ente_web" {
  description = "Ente web applications job configuration."
  type = object({
    image          = string
    gateway_image  = optional(string, "nginx@sha256:970364228b1e4f932abc22d321932816782cca8a20b85a77552a7cfe9acfb3b5")
    primary_domain = string
    count          = optional(number, 1)
    cpu            = optional(number, 20)
    memory         = optional(number, 128)
    gateway_cpu    = optional(number, 20)
    gateway_memory = optional(number, 32)
  })
}

module "ente_web" {
  source = "./jobs/ente-web"

  image              = var.ente_web.image
  gateway_image      = var.ente_web.gateway_image
  primary_domain     = var.ente_web.primary_domain
  group_count        = var.ente_web.count
  cpu                = var.ente_web.cpu
  memory             = var.ente_web.memory
  gateway_cpu        = var.ente_web.gateway_cpu
  gateway_memory     = var.ente_web.gateway_memory
  sidecar_cpu        = var.connect_sidecar.cpu
  sidecar_memory     = var.connect_sidecar.memory
  sidecar_memory_max = var.connect_sidecar.memory_max
}

# Paseo Relay

variable "paseo_relay" {
  description = "Native Paseo relay job configuration."
  type = object({
    image           = string
    hostnames       = list(string)
    subdomain       = optional(string, "paseo")
    source_revision = optional(string, "51960c8a6f0b885dc26a090a967728ea086c801e")
  })
}

moved {
  from = nomad_job.paseo_relay
  to   = module.paseo_relay.nomad_job.paseo_relay
}

module "paseo_relay" {
  source = "./jobs/paseo-relay"

  image                = var.paseo_relay.image
  hostnames            = var.paseo_relay.hostnames
  subdomain            = var.paseo_relay.subdomain
  source_revision      = var.paseo_relay.source_revision
  docker_auth_username = var.ghcr_pull.username
  docker_auth_password = var.ghcr_pull.token
}

# Periodic cluster backups

variable "backup" {
  description = "Periodic rustic + rclone cluster backup job configuration."
  type = object({
    enabled                 = optional(bool, false)
    image                   = optional(string, "")
    cron                    = optional(string, "0 3 * * *")
    time_zone               = optional(string, "UTC")
    snapshot_host           = optional(string, "cluster")
    remote_base_path        = optional(string, "cluster-backups")
    rclone_tpslimit         = optional(number, 4)
    rclone_drive_chunk_size = optional(string, "64M")
    cpu                     = optional(number, 300)
    memory                  = optional(number, 256)
    memory_max              = optional(number, 768)
    ephemeral_disk_mb       = optional(number, 512)
    profiles = optional(map(object({
      order                   = optional(number, 50)
      remote_subpath          = string
      compression             = number
      datapack_size           = optional(string, "32 MiB")
      treepack_size           = optional(string, "4 MiB")
      keep_daily              = number
      keep_weekly             = number
      keep_monthly            = number
      include_consul_snapshot = optional(bool, false)
      postgres_databases      = optional(list(string), [])
      minio_buckets           = optional(list(string), [])
      check_read_data_subset  = optional(string, "1%")
    })), {})
  })
  default = {}
}

module "backup" {
  count  = var.backup.enabled ? 1 : 0
  source = "./jobs/backup"

  image                   = var.backup.image
  docker_auth_username    = var.ghcr_pull.username
  docker_auth_password    = var.ghcr_pull.token
  cron                    = var.backup.cron
  time_zone               = var.backup.time_zone
  snapshot_host           = var.backup.snapshot_host
  remote_base_path        = var.backup.remote_base_path
  rclone_tpslimit         = var.backup.rclone_tpslimit
  rclone_drive_chunk_size = var.backup.rclone_drive_chunk_size
  cluster_ca_pem          = var.cluster_ca_pem
  cpu                     = var.backup.cpu
  memory                  = var.backup.memory
  memory_max              = var.backup.memory_max
  ephemeral_disk_mb       = var.backup.ephemeral_disk_mb
  sidecar_cpu             = var.connect_sidecar.cpu
  sidecar_memory          = var.connect_sidecar.memory
  sidecar_memory_max      = var.connect_sidecar.memory_max
  profiles                = var.backup.profiles
}
