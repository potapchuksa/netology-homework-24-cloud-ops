resource "yandex_storage_bucket" "pictures" {
  bucket = var.bucket_name

  anonymous_access_flags {
    read = true
    list = false
  }

  force_destroy = true
}

resource "yandex_storage_object" "picture" {
  bucket       = yandex_storage_bucket.pictures.bucket
  key          = "picture.jpg"
  source       = "${path.module}/files/picture.jpg"
  content_type = "image/jpeg"
  acl          = "public-read"
}

output "picture_url" {
  value = "https://storage.yandexcloud.net/${yandex_storage_bucket.pictures.bucket}/${yandex_storage_object.picture.key}"
}
