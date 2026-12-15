terraform {
  # Validations reference other input variables, which needs Terraform 1.9 or later.
  required_version = ">= 1.10"

  required_providers {
    kosli = {
      source  = "kosli-dev/kosli"
      version = ">= 0.14"
    }
  }
}
