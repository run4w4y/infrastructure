locals {
  media_bucket          = "media"
  media_upload_username = "media-upload"
  ente_username         = "ente"
  share_username        = "share"
  share_bucket          = "share"
  cv_registry_username  = "cv-registry"
  cv_objects_bucket     = "cv-objects"
  cv_facts_bucket       = "cv-facts"
  backup_username       = "backup"
  ente_buckets = [
    "b2-eu-cen",
    "wasabi-eu-central-2-v3",
    "scw-eu-fr-v3"
  ]
  ente_bucket_prefix = "ente-"
  backup_buckets = concat(
    [for b in local.ente_buckets : "${local.ente_bucket_prefix}${b}"],
    [
      local.cv_objects_bucket,
      local.cv_facts_bucket,
      local.share_bucket,
      local.media_bucket,
    ]
  )
}
