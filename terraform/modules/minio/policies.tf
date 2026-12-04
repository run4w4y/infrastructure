# ente policy for management of the ente-related buckets

data "minio_iam_policy_document" "ente" {
  statement {
    sid       = "EnteBucketsManagement"
    effect    = "Allow"
    actions   = ["s3:*"]
    principal = "*"
    resources = concat(
      [for b in local.ente_buckets : "arn:aws:s3:::${local.ente_bucket_prefix}${b}"],
      [for b in local.ente_buckets : "arn:aws:s3:::${local.ente_bucket_prefix}${b}/*"]
    )
  }
}

resource "minio_iam_policy" "ente" {
  name   = "${minio_iam_user.ente.name}-policy"
  policy = data.minio_iam_policy_document.ente.json
}

resource "minio_iam_user_policy_attachment" "ente" {
  user_name   = minio_iam_user.ente.id
  policy_name = minio_iam_policy.ente.id
}

# share policy for management of the temporary sharing bucket

data "minio_iam_policy_document" "share" {
  statement {
    sid       = "ShareBucketManagement"
    effect    = "Allow"
    actions   = ["s3:*"]
    principal = "*"
    resources = [
      "arn:aws:s3:::${local.share_bucket}",
      "arn:aws:s3:::${local.share_bucket}/*"
    ]
  }
}

resource "minio_iam_policy" "share" {
  name   = "${minio_iam_user.share.name}-policy"
  policy = data.minio_iam_policy_document.share.json
}

resource "minio_iam_user_policy_attachment" "share" {
  user_name   = minio_iam_user.share.id
  policy_name = minio_iam_policy.share.id
}

# The live registry uses the objects bucket and historical facts bucket.

data "minio_iam_policy_document" "cv_registry" {
  statement {
    sid       = "CvBucketDiscovery"
    effect    = "Allow"
    actions   = ["s3:GetBucketLocation", "s3:ListBucket"]
    principal = "*"
    resources = [
      "arn:aws:s3:::${local.cv_objects_bucket}",
      "arn:aws:s3:::${local.cv_facts_bucket}",
    ]
  }

  statement {
    sid       = "CvObjectManagement"
    effect    = "Allow"
    actions   = ["s3:DeleteObject", "s3:GetObject", "s3:PutObject"]
    principal = "*"
    resources = ["arn:aws:s3:::${local.cv_objects_bucket}/*"]
  }

  statement {
    sid       = "CvFactsReadWrite"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:PutObject"]
    principal = "*"
    resources = ["arn:aws:s3:::${local.cv_facts_bucket}/*"]
  }
}

resource "minio_iam_policy" "cv_registry" {
  name   = "${minio_iam_user.cv_registry.name}-policy"
  policy = data.minio_iam_policy_document.cv_registry.json
}

resource "minio_iam_user_policy_attachment" "cv_registry" {
  user_name   = minio_iam_user.cv_registry.id
  policy_name = minio_iam_policy.cv_registry.id
}

resource "minio_s3_bucket_policy" "media_playback" {
  bucket = minio_s3_bucket.media.bucket
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "ReadMediaThroughAuthenticatedProxy"
      Effect    = "Allow"
      Principal = { AWS = ["*"] }
      Action    = ["s3:GetObject"]
      Resource  = ["arn:aws:s3:::${minio_s3_bucket.media.bucket}/*.mp4"]
      Condition = {
        StringEquals = {
          "aws:Referer" = jsondecode(data.vault_kv_secret_v2.media_access.data_json).origin_key
        }
      }
    }]
  })
}

resource "minio_iam_policy" "media_upload" {
  name = "media-upload"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetBucketLocation", "s3:ListBucket", "s3:ListBucketMultipartUploads"]
        Resource = ["arn:aws:s3:::${minio_s3_bucket.media.bucket}"]
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:AbortMultipartUpload", "s3:ListMultipartUploadParts"]
        Resource = ["arn:aws:s3:::${minio_s3_bucket.media.bucket}/*"]
      }
    ]
  })
}

resource "minio_iam_user_policy_attachment" "media_upload" {
  user_name   = minio_iam_user.media_upload.id
  policy_name = minio_iam_policy.media_upload.id
}

# Read-only S3 policy for the cluster backup job.

resource "minio_iam_policy" "backup" {
  name = "${minio_iam_user.backup.name}-readonly"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "BackupBucketDiscovery"
        Effect   = "Allow"
        Action   = ["s3:GetBucketLocation", "s3:ListBucket"]
        Resource = [for b in local.backup_buckets : "arn:aws:s3:::${b}"]
      },
      {
        Sid      = "BackupObjectRead"
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = [for b in local.backup_buckets : "arn:aws:s3:::${b}/*"]
      }
    ]
  })
}

resource "minio_iam_user_policy_attachment" "backup" {
  user_name   = minio_iam_user.backup.id
  policy_name = minio_iam_policy.backup.id
}
