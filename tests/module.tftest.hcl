# Plan-only tests against a mocked provider. They need no Kosli token.
#
# These runs pass controls inline, through var.controls. The tag rules are
# made up for the tests: every control needs a colour and a size.

mock_provider "kosli" {}

variables {
  test_common_tags       = { origin = "test-suite" }
  test_required_tag_keys = ["colour", "size"]
  test_allowed_tag_values = {
    colour = ["red", "green"]
    size   = ["small", "large"]
  }
}

# What the module hands to the provider: merged tags, null for empty links.
run "module_plans_controls" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name        = "With links"
        description = "One.\n\nTwo."
        links       = { docs = "https://example.com" }
        tags        = { colour = "red", size = "small" }
      }
      "CTRL-997" = {
        name = "Without links"
        tags = { colour = "green", size = "large", origin = "hand" }
      }
    }
    common_tags        = var.test_common_tags
    required_tag_keys  = var.test_required_tag_keys
    allowed_tag_values = var.test_allowed_tag_values
  }

  assert {
    condition     = kosli_control.this["CTRL-998"].tags["origin"] == "test-suite"
    error_message = "common_tags must reach every control."
  }

  assert {
    condition     = kosli_control.this["CTRL-997"].tags["origin"] == "hand"
    error_message = "A control's own tag must win over common_tags."
  }

  assert {
    condition     = kosli_control.this["CTRL-998"].links["docs"] == "https://example.com"
    error_message = "Links must reach the provider unchanged."
  }

  assert {
    condition     = kosli_control.this["CTRL-997"].links == null
    error_message = "Empty links must be sent as null."
  }

  assert {
    condition     = kosli_control.this["CTRL-997"].description == null
    error_message = "A missing description must be sent as null."
  }

  assert {
    condition     = kosli_control.this["CTRL-998"].description == "One.\n\nTwo."
    error_message = "Description must reach the provider unchanged."
  }
}

# The required keys are checked after common_tags are merged in, so a key that
# only common_tags supplies satisfies the rule.
run "required_tag_from_common_tags" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name = "Size from common_tags"
        tags = { colour = "red" }
      }
    }
    common_tags        = { size = "small" }
    required_tag_keys  = var.test_required_tag_keys
    allowed_tag_values = var.test_allowed_tag_values
  }

  assert {
    condition     = kosli_control.this["CTRL-998"].tags["size"] == "small"
    error_message = "A required tag supplied by common_tags must satisfy the rule and reach the control."
  }
}

run "rejects_disallowed_tag_value" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name = "Disallowed colour"
        tags = { colour = "blue", size = "small" }
      }
    }
    common_tags        = var.test_common_tags
    required_tag_keys  = var.test_required_tag_keys
    allowed_tag_values = var.test_allowed_tag_values
  }

  expect_failures = [output.controls]
}

run "rejects_missing_required_tag" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name = "No size"
        tags = { colour = "red" }
      }
    }
    common_tags        = var.test_common_tags
    required_tag_keys  = var.test_required_tag_keys
    allowed_tag_values = var.test_allowed_tag_values
  }

  expect_failures = [output.controls]
}

run "rejects_bad_identifier" {
  command = plan

  variables {
    controls = {
      "-CTRL-998" = {
        name = "Leading hyphen"
        tags = { colour = "red", size = "small" }
      }
    }
    common_tags        = var.test_common_tags
    required_tag_keys  = var.test_required_tag_keys
    allowed_tag_values = var.test_allowed_tag_values
  }

  expect_failures = [output.controls]
}

# A name of only spaces counts as empty.
run "rejects_empty_name" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name = "   "
        tags = { colour = "red", size = "small" }
      }
    }
    common_tags        = var.test_common_tags
    required_tag_keys  = var.test_required_tag_keys
    allowed_tag_values = var.test_allowed_tag_values
  }

  expect_failures = [output.controls]
}

# An explicit null passes the type check, because Terraform accepts null for a
# required attribute. It counts as an empty name.
run "rejects_null_name" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name = null
        tags = { colour = "red", size = "small" }
      }
    }
    common_tags        = var.test_common_tags
    required_tag_keys  = var.test_required_tag_keys
    allowed_tag_values = var.test_allowed_tag_values
  }

  expect_failures = [output.controls]
}
