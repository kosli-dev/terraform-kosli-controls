terraform {
  # The oldest Terraform release CI tests this module on.
  required_version = ">= 1.10"

  required_providers {
    kosli = {
      source  = "kosli-dev/kosli"
      version = ">= 0.15"
    }
  }
}
