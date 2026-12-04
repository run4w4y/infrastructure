terraform {
  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "3.6.2"
    }

    vault = {
      source  = "hashicorp/vault"
      version = "~> 4.3"
    }
  }
}

provider "random" {}
