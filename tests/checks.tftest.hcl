# Plan-only tests against a mocked provider. They need no Kosli token.
#
# One rejected plan per check on the control files, and one bad case per
# fixture: `expect_failures` cannot tell one check from another, or assert the
# text of an error. The paths are relative to the repo root.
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

run "rejects_file_that_is_a_list" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/file-is-a-list"
  }

  expect_failures = [output.controls]
}

# Without care in the loader, yamldecode would stop the plan with an error that
# does not name the file.
run "rejects_file_that_does_not_parse" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/file-does-not-parse"
  }

  expect_failures = [output.controls]
}

# A file with only comments decodes to null.
run "rejects_file_with_no_document" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/file-has-no-document"
  }

  expect_failures = [output.controls]
}

# One control per file. Two documents separated by `---` must not load, and
# must not load only the first.
run "rejects_file_with_several_documents" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/file-with-several-documents"
  }

  expect_failures = [output.controls]
}

run "rejects_non_string_description" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/description-number"
  }

  expect_failures = [output.controls]
}

run "rejects_tags_that_are_a_list" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/tags-list"
  }

  expect_failures = [output.controls]
}

run "rejects_links_that_are_a_string" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/links-string"
  }

  expect_failures = [output.controls]
}

run "rejects_tag_without_value" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/tag-without-value"
  }

  expect_failures = [output.controls]
}

run "rejects_boolean_tag" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/boolean-tag"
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

run "rejects_unquoted_date_in_name" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/date-name"
  }

  expect_failures = [output.controls]
}

run "rejects_unquoted_date_in_description" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/date-description"
  }

  expect_failures = [output.controls]
}

run "rejects_unquoted_date_in_link" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/date-link"
  }

  expect_failures = [output.controls]
}

run "rejects_unquoted_date_in_tag" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/date-tag"
  }

  expect_failures = [output.controls]
}

run "rejects_unquoted_time_in_tag" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/time-tag"
  }

  expect_failures = [output.controls]
}

run "rejects_unquoted_date_as_link_name" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/date-link-key"
  }

  expect_failures = [output.controls]
}
