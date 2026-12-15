# Plan-only tests against a mocked provider. They need no Kosli token.
#
# One rejected plan per check on the control files. `expect_failures` cannot
# assert the text of an error, so the phase reports carry each message as
# printed. The paths are relative to the repo root.

mock_provider "kosli" {}

# One bad file beside a good one.
run "rejects_unknown_key" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/unknown-key"
  }

  expect_failures = [kosli_control.this]
}

# No file gives a usable control, so no kosli_control instance is planned.
run "rejects_when_no_file_is_valid" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/only-bad"
  }

  expect_failures = [kosli_control.this]
}
