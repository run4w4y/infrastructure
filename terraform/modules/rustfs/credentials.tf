# read the rustfs root user credentials from vault

data "vault_kv_secret_v2" "rustfs_secret" {
  mount = "secret"
  name  = "rustfs/root-credentials"
}

# save the bucket credentials into vault

resource "vault_kv_secret_v2" "ente_s3_secret" {
  mount = "secret"
  name  = "ente/s3-config"
  data_json = jsonencode({
    access_key = minio_iam_user.ente.id
    secret_key = minio_iam_user.ente.secret
    buckets = {
      for original, res in minio_s3_bucket.ente :
      original => res.bucket
    }
  })
}

resource "vault_kv_secret_v2" "share_s3_secret" {
  mount = "secret"
  name  = "share/s3-config"
  data_json = jsonencode({
    access_key = minio_iam_user.share.id
    secret_key = minio_iam_user.share.secret
    bucket     = minio_s3_bucket.share.bucket
    endpoint   = "https://${var.rustfs_address}"
  })
}

data "vault_kv_secret_v2" "media_access" {
  mount = "secret"
  name  = "traefik/media-access"
}

resource "vault_kv_secret_v2" "media_upload" {
  mount = "secret"
  name  = "media/upload-credentials"
  data_json = jsonencode({
    access_key = minio_iam_user.media_upload.id
    secret_key = minio_iam_user.media_upload.secret
    bucket     = minio_s3_bucket.media.bucket
    endpoint   = "https://${var.rustfs_address}"
    region     = "ru-central"
  })
}

resource "vault_kv_secret_v2" "backup_rustfs_credentials" {
  mount = "secret"
  name  = "backup/rustfs"
  data_json = jsonencode({
    access_key = minio_iam_user.backup.id
    secret_key = minio_iam_user.backup.secret
    endpoint   = "http://127.0.0.1:9000"
    region     = "ru-central"
    buckets    = local.backup_buckets
  })
}
