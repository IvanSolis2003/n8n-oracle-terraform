terraform {
  required_version = ">= 1.5"
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 6.0"
    }
    random = {
      source = "hashicorp/random"
    }
  }
}

provider "oci" {
  config_file_profile = "DEFAULT"
  region              = var.region
}