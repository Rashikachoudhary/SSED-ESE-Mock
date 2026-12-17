variable "frontend_port" {
  description = "Host port for TaskFlow frontend"
  type        = number
  default     = 8082
}

variable "environment" {
  description = "Infrastructure environment label"
  type        = string
  default     = "staging"
}
