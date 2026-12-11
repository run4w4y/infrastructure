resource "nomad_dynamic_host_volume" "rustfs_data" {
  name      = "rustfs-data"
  namespace = "default"

  plugin_id = "mkdir"

  parameters = {
    mode = "0700"
    uid  = "10001"
    gid  = "10001"
  }

  capacity_min = "500 GiB"
  capacity_max = "3 TiB"

  capability {
    access_mode     = "single-node-writer"
    attachment_mode = "file-system"
  }

  constraint {
    attribute = "$${attr.kernel.name}"
    value     = "linux"
  }

  lifecycle {
    prevent_destroy = true
  }
}

output "rustfs_volume_id" {
  value       = nomad_dynamic_host_volume.rustfs_data.id
  description = "The unique ID Nomad assigned to the rustfs-data volume"
}

resource "nomad_dynamic_host_volume" "postgres_data" {
  name      = "postgres-data"
  namespace = "default"

  plugin_id = "mkdir"

  capacity_min = "2 GiB"
  capacity_max = "250 GiB"

  capability {
    access_mode     = "single-node-writer"
    attachment_mode = "file-system"
  }

  constraint {
    attribute = "$${attr.kernel.name}"
    value     = "linux"
  }

  lifecycle {
    prevent_destroy = true
  }
}

output "postgres_volume_id" {
  value       = nomad_dynamic_host_volume.postgres_data.id
  description = "The unique ID Nomad assigned to the postgres-data volume"
}

resource "nomad_dynamic_host_volume" "nats_data" {
  name      = "nats-data"
  namespace = "default"

  plugin_id = "mkdir"

  capacity_min = "1 GiB"
  capacity_max = "10 GiB"

  capability {
    access_mode     = "single-node-writer"
    attachment_mode = "file-system"
  }

  constraint {
    attribute = "$${attr.kernel.name}"
    value     = "linux"
  }

  lifecycle {
    prevent_destroy = true
  }
}

output "nats_volume_id" {
  value       = nomad_dynamic_host_volume.nats_data.id
  description = "The unique ID Nomad assigned to the nats-data volume"
}

resource "nomad_dynamic_host_volume" "hysteria_acme" {
  name      = "hysteria-acme"
  namespace = "default"

  plugin_id = "mkdir"

  parameters = {
    mode = "0700"
    uid  = "65534"
    gid  = "65534"
  }

  capacity_min = "32 MiB"
  capacity_max = "1 GiB"

  capability {
    access_mode     = "single-node-writer"
    attachment_mode = "file-system"
  }

  constraint {
    attribute = "$${attr.kernel.name}"
    value     = "linux"
  }

  lifecycle {
    prevent_destroy = true
  }
}

output "hysteria_acme_volume_id" {
  value       = nomad_dynamic_host_volume.hysteria_acme.id
  description = "The unique ID Nomad assigned to the protected Hysteria ACME volume."
}
