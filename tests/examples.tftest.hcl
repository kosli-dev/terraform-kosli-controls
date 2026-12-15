# Plan-only tests against a mocked provider. They need no Kosli token.
#
# Plans the example the registry shows, so it cannot drift from the module.
# The example calls the module with `source = "../.."`, which is the code in
# this checkout.

mock_provider "kosli" {}

run "example_basic" {
  command = plan

  module {
    source = "./examples/basic"
  }

  assert {
    condition     = output.identifiers == tolist(["CTRL-001", "CTRL-002", "CTRL-003"])
    error_message = "examples/basic must plan its three controls, got ${join(", ", output.identifiers)}."
  }

  assert {
    condition     = output.files["CTRL-001"] == "CTRL-001-code-review.yaml"
    error_message = "examples/basic must load its controls from its controls directory."
  }
}
