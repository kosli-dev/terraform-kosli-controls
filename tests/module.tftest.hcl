# Plan-only tests against a mocked provider. They need no Kosli token.

mock_provider "kosli" {}

# Placeholder until phase 1 ports the module's runs. It gives CI something to
# execute, and proves that `terraform init` and the mocked provider work on
# every Terraform version in the CI matrix.
run "placeholder" {
  command = plan

  assert {
    condition     = path.root != ""
    error_message = "The placeholder run always passes."
  }
}
