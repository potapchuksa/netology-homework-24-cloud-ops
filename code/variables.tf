variable "auth_key_file" {
  type        = string
  description = "Path to or the contents of the Service Account file in JSON format"
  default = "~/.authorized_key.json"
}

variable "cloud_id" {
  type        = string
}

variable "folder_id" {
  type        = string
}

variable "default_zone" {
  type        = string
  default     = "ru-central1-a"
}

variable "ssh_key" {
  type        = string
}

variable "service_account_name" {
  type        = string
  description = "Existing service account used by Terraform and the instance group"
  default     = "sa-terraform"
}

variable "bucket_name" {
  type        = string
  description = "Globally unique Object Storage bucket name"
  default     = "potapchuk-sergey-20261129"
}

variable "lamp_image_id" {
  type        = string
  description = "LAMP image from the assignment"
  default     = "fd827b91d99psvq5fjit"
}
