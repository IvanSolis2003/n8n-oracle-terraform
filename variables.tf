variable "region" {
  type = string
}

variable "compartment_ocid" {
  type = string
}

variable "ssh_public_key_path" {
  type = string
}

variable "my_ip_cidr" {
  type = string
}

variable "domain" {
  type = string
}

variable "domain_micro" {
  type = string
}

variable "n8n_version" {
  type = string
}

variable "n8n_encryption_key" {
  type      = string
  sensitive = true
}

variable "ocpus" {
  type    = number
  default = 1
}

variable "memory_gb" {
  type    = number
  default = 6
}