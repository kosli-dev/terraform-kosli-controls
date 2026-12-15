# The provider reads KOSLI_API_TOKEN and KOSLI_ORG from the environment.
provider "kosli" {}

module "controls" {
  # In your own configuration, use the registry address and pin a version:
  #
  #   source  = "kosli-dev/controls/kosli"
  #   version = "0.1.0"
  #
  # The relative path is here so that the tests in this repo plan the example
  # against the module code beside it.
  source = "../.."

  # An absolute path. A relative one resolves against the directory you run
  # Terraform in, not against this file.
  controls_dir = "${path.module}/controls"

  common_tags       = { managed-by = "terraform" }
  required_tag_keys = ["lifecycle"]
  allowed_tag_values = {
    lifecycle = ["build", "run", "ongoing"]
  }

  require_filename_prefix = true
  require_description     = true
}
