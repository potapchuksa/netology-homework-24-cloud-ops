data "yandex_iam_service_account" "terraform" {
  name      = var.service_account_name
  folder_id = var.folder_id
}

resource "yandex_vpc_security_group" "lamp" {
  name       = "lamp-sg"
  network_id = yandex_vpc_network.my-network.id

  ingress {
    description    = "HTTP"
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "SSH"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description    = "outbound"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
    from_port      = 0
    to_port        = 65535
  }
}

resource "yandex_compute_instance_group" "lamp-group" {
  name               = "lamp-group"
  service_account_id = data.yandex_iam_service_account.terraform.id

  instance_template {
    platform_id = "standard-v3"
    name        = "lamp-{instance.index}"
    hostname    = "lamp-{instance.index}"

    resources {
      cores         = 2
      memory        = 1
      core_fraction = 20
    }

    boot_disk {
      mode = "READ_WRITE"
      initialize_params {
        image_id = var.lamp_image_id
        size     = 5
        type     = "network-hdd"
      }
    }

    network_interface {
      network_id         = yandex_vpc_network.my-network.id
      subnet_ids         = [yandex_vpc_subnet.public.id]
      nat                = true
      security_group_ids = [yandex_vpc_security_group.lamp.id]
    }

    metadata = {
      ssh-keys = "ubuntu:${var.ssh_key}"
      user-data = templatefile("${path.module}/files/lamp-init.sh.tftpl", {
        picture_url = "https://storage.yandexcloud.net/${yandex_storage_bucket.pictures.bucket}/${yandex_storage_object.picture.key}"
      })
    }

    scheduling_policy {
      preemptible = true
    }
  }

  scale_policy {
    fixed_scale {
      size = 3
    }
  }

  allocation_policy {
    zones = [var.default_zone]
  }

  deploy_policy {
    max_unavailable  = 1
    max_creating     = 1
    max_expansion    = 0
    max_deleting     = 1
    startup_duration = 60
  }

  health_check {
    http_options {
      port = 80
      path = "/"
    }
    interval            = 5
    timeout             = 2
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  # Встроенная целевая группа у instance group одна. Её занимает сетевой балансировщик.
  # Адреса для Application Load Balancer собираются отдельно в alb.tf.
  load_balancer {
    target_group_name = "lamp-target-group"
  }
}
