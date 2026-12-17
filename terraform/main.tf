locals {
  app_env = {
    for line in split("\n", file("${path.module}/../.env")) :
    trimspace(split("=", line)[0]) =>
    trimspace(join("=", slice(split("=", line), 1, length(split("=", line)))))
    if trimspace(line) != "" &&
    !startswith(trimspace(line), "#") &&
    strcontains(line, "=")
  }
}

resource "docker_network" "taskflow" {
  name   = "tf-ssed-network"
  driver = "bridge"
}

resource "docker_volume" "postgres_data" {
  name = "tf-ssed-postgres-data"
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "redis" {
  name         = "redis:7-alpine"
  keep_locally = true
}

resource "docker_image" "backend" {
  name         = "localhost:5000/ssed-backend:1.0.0"
  keep_locally = true
}

resource "docker_image" "frontend" {
  name         = "localhost:5000/ssed-frontend:1.0.0"
  keep_locally = true
}

resource "docker_container" "postgres" {
  name    = "tf-ssed-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${local.app_env["POSTGRES_DB"]}",
    "POSTGRES_USER=${local.app_env["POSTGRES_USER"]}",
    "POSTGRES_PASSWORD=${local.app_env["POSTGRES_PASSWORD"]}"
  ]

  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["postgres"]
  }

  volumes {
    volume_name    = docker_volume.postgres_data.name
    container_path = "/var/lib/postgresql/data"
  }

  upload {
    content = file("${path.module}/../backend/db/init.sql")
    file    = "/docker-entrypoint-initdb.d/init.sql"
  }

  healthcheck {
    test = [
      "CMD-SHELL",
      "pg_isready -U $POSTGRES_USER -d $POSTGRES_DB"
    ]

    interval = "5s"
    timeout  = "5s"
    retries  = 10
  }

  wait         = true
  wait_timeout = 120

  labels {
    label = "project"
    value = "TaskFlow"
  }
}

resource "docker_container" "redis" {
  name    = "tf-ssed-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["redis"]
  }

  healthcheck {
    test     = ["CMD", "redis-cli", "ping"]
    interval = "5s"
    timeout  = "5s"
    retries  = 10
  }

  wait         = true
  wait_timeout = 120

  labels {
    label = "project"
    value = "TaskFlow"
  }
}

resource "docker_container" "backend" {
  name    = "tf-ssed-backend"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"

  env = [
    for key, value in local.app_env :
    "${key}=${value}"
  ]

  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["backend"]
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis
  ]

  labels {
    label = "project"
    value = "TaskFlow"
  }
}

resource "docker_container" "frontend" {
  name    = "tf-ssed-frontend"
  image   = docker_image.frontend.image_id
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.frontend_port
  }

  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["frontend"]
  }

  depends_on = [
    docker_container.backend
  ]

  labels {
    label = "project"
    value = "TaskFlow"
  }

  labels {
    label = "environment"
    value = var.environment
  }
}
