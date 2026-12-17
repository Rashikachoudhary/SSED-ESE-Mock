output "app_url" {
  description = "TaskFlow frontend access URL"
  value       = "http://localhost:${var.frontend_port}"
}

output "health_endpoint" {
  description = "TaskFlow backend health endpoint"
  value       = "http://localhost:${var.frontend_port}/health"
}

output "network_name" {
  description = "Terraform-managed Docker network"
  value       = docker_network.taskflow.name
}

output "container_names" {
  description = "Terraform-managed TaskFlow containers"

  value = [
    docker_container.frontend.name,
    docker_container.backend.name,
    docker_container.postgres.name,
    docker_container.redis.name
  ]
}
