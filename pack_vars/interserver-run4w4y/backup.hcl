# Environment configuration for the periodic cluster backup Nomad Pack.
# docker_image_* and optional registry auth are supplied at deploy time.
job_name                = "backup"
cron                    = "0 3 * * *"
time_zone               = "UTC"
snapshot_host           = "interserver-run4w4y"
remote_base_path        = "cluster-backups"
rclone_tpslimit         = 4
rclone_drive_chunk_size = "64M"
cpu                     = 300
memory                  = 256
memory_max              = 768
ephemeral_disk_mb       = 512
sidecar_cpu             = 50
sidecar_memory          = 64
sidecar_memory_max      = 128

profiles = [
  {
    name                    = "cluster-state"
    remote_subpath          = "cluster-state"
    compression             = 3
    datapack_size           = "32 MiB"
    treepack_size           = "4 MiB"
    keep_daily              = 14
    keep_weekly             = 8
    keep_monthly            = 6
    include_consul_snapshot = true
    postgres_databases      = ["ente_db", "cv_registry"]
    rustfs_buckets          = ["cv-objects", "cv-facts", "share"]
    check_read_data_subset  = "5%"
  },
  {
    name                    = "cluster-blobs"
    remote_subpath          = "cluster-blobs"
    compression             = 0
    datapack_size           = "64 MiB"
    treepack_size           = "4 MiB"
    keep_daily              = 7
    keep_weekly             = 4
    keep_monthly            = 3
    include_consul_snapshot = false
    postgres_databases      = []
    rustfs_buckets          = ["ente-b2-eu-cen", "media"]
    check_read_data_subset  = "1%"
  },
]
