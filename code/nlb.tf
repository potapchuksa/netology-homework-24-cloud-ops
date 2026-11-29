resource "yandex_lb_network_load_balancer" "lamp-nlb" {
  name = "lamp-nlb"

  listener {
    name = "http"
    port = 80
    external_address_spec {
      ip_version = "ipv4"
    }
  }

  attached_target_group {
    target_group_id = yandex_compute_instance_group.lamp-group.load_balancer[0].target_group_id

    healthcheck {
      name                = "http"
      interval            = 2
      timeout             = 1
      healthy_threshold   = 2
      unhealthy_threshold = 2
      http_options {
        port = 80
        path = "/"
      }
    }
  }
}

output "nlb_external_ip" {
  value = one(flatten([
    for listener in yandex_lb_network_load_balancer.lamp-nlb.listener : [
      for spec in listener.external_address_spec : spec.address
    ]
  ]))
}
