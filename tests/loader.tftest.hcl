# Plan-only tests against a mocked provider. They need no Kosli token.
#
# These runs load control files from tests/fixtures. The paths are relative to
# the repo root, which is where `terraform test` runs.

mock_provider "kosli" {}

run "loads_yaml_and_yml" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/valid"
  }

  assert {
    condition     = length(kosli_control.this) == 2
    error_message = "Expected 2 controls from tests/fixtures/valid, got ${length(kosli_control.this)}."
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].name == "Code Review"
    error_message = "A .yaml file must load."
  }

  assert {
    condition     = kosli_control.this["CTRL-002"].name == "Static Analysis"
    error_message = "A .yml file must load."
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].description == "First paragraph of a fixture description.\n\nSecond paragraph, after one blank line.\n\nThird paragraph."
    error_message = "Description must load byte for byte, with no trailing newline."
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].tags["control-id"] == "1.10"
    error_message = "A quoted control-id must survive as the string \"1.10\"."
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].links["runbook"] == "https://example.com/runbook"
    error_message = "Links must load unchanged."
  }

  assert {
    condition     = kosli_control.this["CTRL-002"].description == null
    error_message = "A file without a description must send null."
  }

  assert {
    condition     = kosli_control.this["CTRL-002"].links == null
    error_message = "A file without links must send null."
  }
}

run "ignores_subdirectories" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/valid"
  }

  assert {
    condition     = output.identifiers == tolist(["CTRL-001", "CTRL-002"])
    error_message = "Only files at the top level of controls_dir load, got ${join(", ", output.identifiers)}."
  }

  assert {
    condition     = !contains(keys(kosli_control.this), "CTRL-003")
    error_message = "A file in a subdirectory must be ignored."
  }
}

run "inline_only" {
  command = plan

  variables {
    controls = {
      "CTRL-998" = {
        name = "Inline"
      }
    }
  }

  assert {
    condition     = output.identifiers == tolist(["CTRL-998"])
    error_message = "With controls_dir unset, only the inline controls are planned."
  }

  assert {
    condition     = length(output.files) == 0
    error_message = "With controls_dir unset, no file is read."
  }
}

run "merges_files_and_inline" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/valid"
    controls = {
      "CTRL-998" = {
        name = "Inline"
        tags = { colour = "green" }
      }
    }
    common_tags = { origin = "test-suite" }
  }

  assert {
    condition     = output.identifiers == tolist(["CTRL-001", "CTRL-002", "CTRL-998"])
    error_message = "Files and the inline map must merge, got ${join(", ", output.identifiers)}."
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].tags["origin"] == "test-suite"
    error_message = "common_tags must reach a control loaded from a file."
  }

  assert {
    condition     = kosli_control.this["CTRL-002"].tags["origin"] == "test-suite"
    error_message = "common_tags must reach a file control that has no tags of its own."
  }

  assert {
    condition     = kosli_control.this["CTRL-998"].tags["origin"] == "test-suite"
    error_message = "common_tags must reach an inline control."
  }
}

run "outputs_controls_and_files" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/valid"
    controls = {
      "CTRL-998" = {
        name = "Inline"
      }
    }
    common_tags = { origin = "test-suite" }
  }

  assert {
    condition     = length(output.files) == 2
    error_message = "files must list the file-loaded controls only."
  }

  assert {
    condition     = output.files["CTRL-001"] == "CTRL-001-code-review.yaml"
    error_message = "files must map an identifier to its file name, without the directory."
  }

  assert {
    condition     = output.files["CTRL-002"] == "CTRL-002-sast.yml"
    error_message = "files must map an identifier to its file name, without the directory."
  }

  assert {
    condition     = sort(keys(output.controls)) == tolist(["CTRL-001", "CTRL-002", "CTRL-998"])
    error_message = "controls must hold every control, from files and from the inline map."
  }

  assert {
    condition     = output.controls["CTRL-001"].tags["control-id"] == "1.10"
    error_message = "controls must carry a file control's tags."
  }

  assert {
    condition     = !contains(keys(output.controls["CTRL-001"].tags), "origin")
    error_message = "controls holds each control as written. common_tags are not merged in."
  }

  assert {
    condition     = output.controls["CTRL-002"].description == null && length(output.controls["CTRL-002"].links) == 0 && length(output.controls["CTRL-002"].tags) == 0
    error_message = "A file control without optional keys has a null description and empty links and tags, like an inline control."
  }

  assert {
    condition     = output.controls["CTRL-998"].name == "Inline"
    error_message = "controls must carry the inline controls."
  }
}

# A null input must behave like an omitted one, and must not crash a validation.
run "null_inputs_use_defaults" {
  command = plan

  variables {
    controls_dir            = null
    controls                = null
    common_tags             = null
    required_tag_keys       = null
    allowed_tag_values      = null
    require_filename_prefix = null
    require_description     = null
  }

  assert {
    condition     = length(kosli_control.this) == 0
    error_message = "Null inputs must fall back to the defaults and plan no controls."
  }
}

# Kosli trims a name and a description and drops the "/" at the end of a link.
# The module does not: it hands the provider the values as written, and the
# provider (0.15.0 and later) keeps them in state.
run "sends_values_as_written" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/as-written"
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].name == " As Written "
    error_message = "The spaces around a name must be kept."
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].description == "This text ends in a newline.\n"
    error_message = "The newline at the end of a description must be kept."
  }

  assert {
    condition     = kosli_control.this["CTRL-001"].links["docs"] == "https://example.com/docs/"
    error_message = "The \"/\" at the end of a link must be kept."
  }
}

run "keeps_quoted_dates_and_explicit_timestamps" {
  command = plan

  variables {
    controls_dir = "tests/fixtures/date-quoted"
  }

  assert {
    condition = (
      kosli_control.this["CTRL-001"].name == "2026-06-30" &&
      kosli_control.this["CTRL-001"].description == "2026-06-30" &&
      kosli_control.this["CTRL-001"].links["review"] == "2026-06-30" &&
      kosli_control.this["CTRL-001"].tags["next-review"] == "2026-06-30" &&
      kosli_control.this["CTRL-001"].links["2026-06-30"] == "https://example.com/review" &&
      kosli_control.this["CTRL-001"].tags["previous"] == "2026-06-30T00:00:00Z" &&
      kosli_control.this["CTRL-001"].tags["reviewed"] == "2026-06-30 14:30:00" &&
      kosli_control.this["CTRL-001"].tags["approved"] == "2026-06-30T14:30:00+02:00"
    )
    error_message = "Quoted dates and explicit timestamps must load unchanged."
  }
}
