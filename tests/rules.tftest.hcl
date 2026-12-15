# Plan-only tests against a mocked provider. They need no Kosli token.
#
# The rules every control is held to, wherever it comes from. The inline runs
# for the four basic rules are in module.tftest.hcl. These runs prove the same
# rules on controls loaded from files, and cover the two optional rules.
#
# One bad case per fixture: `expect_failures` cannot tell one check from
# another. The phase reports carry each message as printed.

mock_provider "kosli" {}

variables {
  test_required_tag_keys = ["colour", "size"]
  test_allowed_tag_values = {
    colour = ["red", "green"]
    size   = ["small", "large"]
  }
}

run "rejects_file_bad_identifier" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/bad-identifier"
  }

  expect_failures = [output.controls]
}

run "rejects_file_empty_name" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/empty-name"
  }

  expect_failures = [output.controls]
}

run "rejects_file_missing_required_tag" {
  command = plan

  variables {
    controls_dir       = "tests/fixtures/missing-tag"
    required_tag_keys  = var.test_required_tag_keys
    allowed_tag_values = var.test_allowed_tag_values
  }

  expect_failures = [output.controls]
}

run "rejects_file_disallowed_tag_value" {
  command = plan

  variables {
    controls_dir       = "tests/fixtures/bad-tag-value"
    required_tag_keys  = var.test_required_tag_keys
    allowed_tag_values = var.test_allowed_tag_values
  }

  expect_failures = [output.controls]
}

# The same fixtures as the two rejected runs above plan cleanly when no rule
# is set.
run "tag_rules_default_off" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/bad-tag-value"
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].tags["colour"] == "blue"
    error_message = "With no allowed_tag_values, any tag value is accepted."
  }
}

run "rejects_filename_without_prefix" {
  command = plan

  variables {
    controls_dir            = "tests/fixtures/no-prefix"
    require_filename_prefix = true
  }

  expect_failures = [output.controls]
}

run "rejects_missing_description" {
  command = plan

  variables {
    controls_dir        = "tests/fixtures/no-description"
    require_description = true
  }

  expect_failures = [output.controls]
}

# require_description covers inline controls too. A description of only
# spaces counts as missing.
run "rejects_inline_missing_description" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name        = "Blank description"
        description = "   "
      }
    }
    require_description = true
  }

  expect_failures = [output.controls]
}

run "filename_prefix_rule_default_off" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/no-prefix"
  }

  assert {
    condition     = output.files["CTRL-001"] == "code-review.yaml"
    error_message = "Without require_filename_prefix, a file may have any name."
  }
}

run "description_rule_default_off" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/no-description"
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].description == null
    error_message = "Without require_description, a control may have no description."
  }
}

# Both rules on, and every control meets them. require_filename_prefix has
# nothing to say about an inline control, which has no file name.
run "optional_rules_pass_when_met" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/rules-met"
    controls = {
      "CTRL-998" = {
        name        = "Inline"
        description = "An inline control with a description."
      }
    }
    require_filename_prefix = true
    require_description     = true
  }

  assert {
    condition     = output.identifiers == tolist(["CTRL-001", "CTRL-002", "CTRL-998"])
    error_message = "With both rules on and met, every control is planned, got ${join(", ", output.identifiers)}."
  }
}

# Kosli compares identifiers without regard to case, so these two files would
# be one control there.
run "rejects_identifiers_that_differ_only_in_case" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/case-duplicate"
  }

  expect_failures = [output.controls]
}

# CTRL-001 is in tests/fixtures/valid.
run "rejects_case_duplicate_file_and_inline" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/valid"
    controls = {
      "ctrl-001" = {
        name = "Inline Code Review"
      }
    }
  }

  expect_failures = [output.controls]
}

# Kosli accepts a tag key that starts with a letter or number and holds only
# letters, numbers, '.', '-', '_' and '~'.
run "rejects_file_bad_tag_key" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/bad-tag-key"
  }

  expect_failures = [output.controls]
}

run "rejects_inline_bad_tag_key" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name = "Tag key with a space"
        tags = { "review board" = "weekly" }
      }
    }
  }

  expect_failures = [output.controls]
}

run "rejects_bad_common_tag_key" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name = "Inline"
      }
    }
    common_tags = { "managed by" = "terraform" }
  }

  expect_failures = [output.controls]
}
