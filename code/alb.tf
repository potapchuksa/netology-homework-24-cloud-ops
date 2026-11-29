resource "yandex_vpc_security_group" "alb" {
  name       = "lamp-alb-sg"
  network_id = yandex_vpc_network.my-network.id

  ingress {
    description    = "HTTP from clients"
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description       = "Yandex health checks of the balancer nodes"
    protocol          = "TCP"
    predefined_target = "loadbalancer_healthchecks"
    from_port         = 0
    to_port           = 65535
  }

  egress {
    description    = "HTTP to the instance group"
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["192.168.10.0/24"]
  }
}

# Вторая встроенная целевая группа в instance group запрещена API.
# Здесь список адресов тех же машин. Он обновляется на следующем apply.
resource "yandex_alb_target_group" "lamp" {
  name = "lamp-alb-target-group"

  target {
    subnet_id  = yandex_vpc_subnet.public.id
    ip_address = yandex_compute_instance_group.lamp-group.instances[0].network_interface[0].ip_address
  }

  target {
    subnet_id  = yandex_vpc_subnet.public.id
    ip_address = yandex_compute_instance_group.lamp-group.instances[1].network_interface[0].ip_address
  }

  target {
    subnet_id  = yandex_vpc_subnet.public.id
    ip_address = yandex_compute_instance_group.lamp-group.instances[2].network_interface[0].ip_address
  }
}

resource "yandex_alb_backend_group" "lamp" {
  name = "lamp-backend-group"

  http_backend {
    name             = "lamp-http"
    weight           = 1
    port             = 80
    target_group_ids = [yandex_alb_target_group.lamp.id]

    healthcheck {
      timeout             = "1s"
      interval            = "2s"
      healthy_threshold   = 2
      unhealthy_threshold = 2
      healthcheck_port    = 80
      http_healthcheck {
        path = "/"
      }
    }
  }
}

resource "yandex_alb_http_router" "lamp" {
  name = "lamp-http-router"
}

resource "yandex_alb_virtual_host" "lamp" {
  name           = "lamp-virtual-host"
  http_router_id = yandex_alb_http_router.lamp.id

  route {
    name = "lamp"
    http_route {
      http_match {
        path {
          prefix = "/"
        }
      }
      http_route_action {
        backend_group_id = yandex_alb_backend_group.lamp.id
        timeout          = "60s"
      }
    }
  }
}

resource "yandex_alb_load_balancer" "lamp-alb" {
  name               = "lamp-alb"
  network_id         = yandex_vpc_network.my-network.id
  security_group_ids = [yandex_vpc_security_group.alb.id]

  allocation_policy {
    location {
      zone_id   = var.default_zone
      subnet_id = yandex_vpc_subnet.public.id
    }
  }

  listener {
    name = "http"
    endpoint {
      address {
        external_ipv4_address {}
      }
      ports = [80]
    }
    http {
      handler {
        http_router_id = yandex_alb_http_router.lamp.id
      }
    }
  }
}

output "alb_external_ip" {
  value = one(flatten([
    for listener in yandex_alb_load_balancer.lamp-alb.listener : [
      for endpoint in listener.endpoint : [
        for address in endpoint.address : [
          for external in address.external_ipv4_address : external.address
        ]
      ]
    ]
  ]))
}
