resource "yandex_storage_bucket" "pictures" {
  bucket = var.bucket_name

  anonymous_access_flags {
    read = true
    list = false
  }

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        kms_master_key_id = yandex_kms_symmetric_key.pictures.id
        sse_algorithm     = "aws:kms"
      }
    }
  }

  force_destroy = true
}

# Шифрование бакета действует на новые объекты. Смена ключа заставляет залить картинку ещё раз.
resource "terraform_data" "picture_encryption" {
  input = yandex_kms_symmetric_key.pictures.id
}

resource "yandex_storage_object" "picture" {
  bucket       = yandex_storage_bucket.pictures.bucket
  key          = "picture.jpg"
  source       = "${path.module}/files/picture.jpg"
  content_type = "image/jpeg"
  acl          = "public-read"

  lifecycle {
    replace_triggered_by = [terraform_data.picture_encryption]
  }
}

output "picture_url" {
  value = "https://storage.yandexcloud.net/${yandex_storage_bucket.pictures.bucket}/${yandex_storage_object.picture.key}"
}
