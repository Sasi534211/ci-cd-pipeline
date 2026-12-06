terraform {
  required_version = ">= 1.6.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

variable "app_image_id" {
  description = "ID of the application image built by Docker before deployment."
  type        = string
}

resource "docker_network" "app" {
  name   = "pipeline-status-network"
  driver = "bridge"
}

resource "docker_container" "app" {
  name  = "pipeline-status-app"
  image = var.app_image_id

  networks_advanced {
    name = docker_network.app.name
  }
}

resource "docker_image" "nginx" {
  name         = "nginx:1.28-alpine"
  keep_locally = true
}

resource "docker_container" "proxy" {
  name  = "pipeline-status-proxy"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.app.name
  }

  ports {
    internal = 80
    external = 8080
    ip       = "127.0.0.1"
  }

  volumes {
    host_path      = abspath("${path.module}/../nginx/default.conf")
    container_path = "/etc/nginx/conf.d/default.conf"
    read_only      = true
  }

  depends_on = [docker_container.app]
}

output "application_url" {
  description = "HTTP endpoint exposed on the Docker host."
  value       = "http://127.0.0.1:8080"
}

output "app_container_name" {
  value = docker_container.app.name
}

output "proxy_container_name" {
  value = docker_container.proxy.name
}

output "network_name" {
  value = docker_network.app.name
}
