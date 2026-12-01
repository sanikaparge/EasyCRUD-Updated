variable "state_bucket" {
  type = string
}

variable "admin_cidr" {
  type        = string
  description = "Only this address can open Jenkins, for example 203.0.113.10/32"
}

variable "git_repo_url" {
  type = string
}

variable "git_branch" {
  type    = string
  default = "main"
}
