# Plan-only tests against a mocked provider. They need no Kosli token.
#
# One rejected plan per check on the control files. `expect_failures` cannot
# assert the text of an error, so the phase reports carry each message as
# printed. The paths are relative to the repo root.
#
# The file checks are preconditions on the `controls` output. The two checks on
# the directory itself are validations on `controls_dir`.

mock_provider "kosli" {}

# One bad file beside a good one.
run "rejects_unknown_key" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/unknown-key"
  }

  expect_failures = [output.controls]
}

# No file gives a usable control, so no kosli_control instance is planned. A
# check that ran once per control would never run here.
run "rejects_when_no_file_is_valid" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/only-bad"
  }

  expect_failures = [output.controls]
}

run "rejects_duplicate_across_files" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/duplicate-files"
  }

  expect_failures = [output.controls]
}

# CTRL-001 is also in tests/fixtures/valid.
run "rejects_duplicate_file_and_inline" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/valid"
    controls = {
      "CTRL-001" = {
        name = "Inline Code Review"
      }
    }
  }

  expect_failures = [output.controls]
}

# An unquoted `control-id: 1.10` is the number 1.1 in YAML.
run "rejects_non_string_tag" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/numeric-tag"
  }

  expect_failures = [output.controls]
}

run "rejects_non_string_link" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/non-string-link"
  }

  expect_failures = [output.controls]
}

run "rejects_missing_identifier" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/missing-identifier"
  }

  expect_failures = [output.controls]
}

run "rejects_missing_name" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/missing-name"
  }

  expect_failures = [output.controls]
}

# A list, a file that does not parse, and a file with no document.
run "rejects_file_that_is_not_a_mapping" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/not-a-mapping"
  }

  expect_failures = [output.controls]
}

# A description that is not a string, tags and links that are not mappings,
# and a tag with no value or a boolean value.
run "rejects_other_wrong_types" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/wrong-types"
  }

  expect_failures = [output.controls]
}

# A directory with no control files is far more often a wrong path than a wish
# for zero controls, and zero controls would plan every control for removal.
run "rejects_empty_directory" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/empty"
  }

  expect_failures = [var.controls_dir]
}

run "rejects_missing_directory" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/does-not-exist"
  }

  expect_failures = [var.controls_dir]
}
