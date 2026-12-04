terraform {
  required_providers {
    consul = {
      source  = "hashicorp/consul"
      version = "2.21.0"
    }

    infisical = {
      source  = "Infisical/infisical"
      version = "~> 0.16"
    }
  }
}
