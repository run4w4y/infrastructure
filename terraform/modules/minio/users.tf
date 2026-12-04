resource "minio_iam_user" "ente" {
  name = local.ente_username
}

resource "minio_iam_user" "share" {
  name = local.share_username
}

resource "minio_iam_user" "cv_registry" {
  name = local.cv_registry_username
}

resource "minio_iam_user" "media_upload" {
  name = local.media_upload_username
}

resource "minio_iam_user" "backup" {
  name = local.backup_username
}
