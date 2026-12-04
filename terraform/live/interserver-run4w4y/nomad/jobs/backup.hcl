# Periodic cluster backup job (rustic + rclone -> Google Drive).
# Flip enabled = true and set image to the digest-pinned
# ghcr.io/run4w4y/cluster-backup:<sha>@sha256:<digest> output from build-backup.yml
# once Infisical backup secrets have been populated and applied in vault/.
locals {
  config = {
    enabled                 = false
    image                   = ""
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
    profiles = {
      cluster-state = {
        order                   = 10
        remote_subpath          = "cluster-state"
        compression             = 3
        datapack_size           = "32 MiB"
        treepack_size           = "4 MiB"
        keep_daily              = 14
        keep_weekly             = 8
        keep_monthly            = 6
        include_consul_snapshot = true
        postgres_databases      = ["ente_db", "cv_registry"]
        minio_buckets           = ["cv-objects", "cv-facts", "share"]
        check_read_data_subset  = "5%"
      }
      cluster-blobs = {
        order                   = 20
        remote_subpath          = "cluster-blobs"
        compression             = 0
        datapack_size           = "64 MiB"
        treepack_size           = "4 MiB"
        keep_daily              = 7
        keep_weekly             = 4
        keep_monthly            = 3
        include_consul_snapshot = false
        postgres_databases      = []
        minio_buckets           = ["ente-b2-eu-cen", "media"]
        check_read_data_subset  = "1%"
      }
    }
  }
}
