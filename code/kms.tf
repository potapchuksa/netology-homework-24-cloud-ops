resource "yandex_kms_symmetric_key" "pictures" {
  name              = "pictures-key"
  description       = "Key for the picture bucket"
  default_algorithm = "AES_256"
  rotation_period   = "8760h"
}
