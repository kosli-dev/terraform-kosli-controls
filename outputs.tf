output "versions" {
  description = "Control version in Kosli, keyed by identifier. Kosli increments it when a name, description or link changes, not when only tags change."
  value       = { for id, c in kosli_control.this : id => c.version }
}

output "identifiers" {
  description = "Identifiers of every control this module manages, sorted."
  value       = sort(keys(kosli_control.this))
}

output "controls" {
  description = "Every control this module manages, from files and from the inline map, keyed by identifier. Each has `name`, `description`, `links` and `tags` as written, before `common_tags` are merged in."
  value       = local.controls

  # Every check lives here: first the checks on the control files, then the
  # rules on every control. An output is evaluated once per
  # plan and adds nothing to state. A precondition on kosli_control.this runs
  # once per control, so it repeats its error and never runs when no file gives
  # a control. A validation on var.controls_dir cannot read locals that are
  # built from var.controls_dir. Each message lists every offending file.

  precondition {
    condition     = length(local.file_problems.not_a_mapping) == 0
    error_message = "Control files that are not a YAML mapping: ${join(", ", local.file_problems.not_a_mapping)}. Each file must hold one control as a mapping with the keys ${join(", ", local.control_file_keys)}. A file that is empty, does not parse as YAML, or holds several documents separated by `---` is listed here too: one control per file."
  }

  precondition {
    condition     = length(local.file_problems.unknown_keys) == 0
    error_message = "Control files with an unknown top-level key: ${join("; ", local.file_problems.unknown_keys)}. Allowed keys: ${join(", ", local.control_file_keys)}."
  }

  precondition {
    condition     = length(local.file_problems.no_identifier) == 0
    error_message = "Control files without an identifier: ${join(", ", local.file_problems.no_identifier)}. Each file needs a top-level `identifier` that is a string."
  }

  precondition {
    condition     = length(local.file_problems.no_name) == 0
    error_message = "Control files without a name: ${join(", ", local.file_problems.no_name)}. Each file needs a top-level `name` that is a string."
  }

  precondition {
    condition     = length(local.file_problems.not_strings) == 0
    error_message = "Control files with a non-string value or an unquoted date or time: ${join("; ", local.file_problems.not_strings)}. `description` and every value under `links` and `tags` must be a string, and `links` and `tags` must be mappings. Quote numbers, booleans, dates and times. YAML reads 1.10 as the number 1.1 and 2026-06-30 as 2026-06-30T00:00:00Z."
  }

  precondition {
    condition     = length(local.file_problems.duplicate_in_files) == 0
    error_message = "Identifiers used by more than one control file: ${join("; ", local.file_problems.duplicate_in_files)}."
  }

  precondition {
    condition     = length(local.file_problems.duplicate_inline) == 0
    error_message = "Identifiers used by a control file and by the inline `controls` map: ${join("; ", local.file_problems.duplicate_inline)}. Keep each control in one place."
  }

  precondition {
    condition     = length(local.control_problems.bad_identifiers) == 0
    error_message = "Invalid control identifiers: ${join(", ", local.control_problems.bad_identifiers)}. An identifier must start with a letter or number and contain only letters, numbers, '.', '-', '_' and '~'."
  }

  precondition {
    condition     = length(local.control_problems.identifiers_differing_in_case) == 0
    error_message = "Identifiers that differ only in case: ${join("; ", local.control_problems.identifiers_differing_in_case)}. Kosli compares identifiers without regard to case, so these would be the same control."
  }

  precondition {
    condition     = length(local.control_problems.empty_names) == 0
    error_message = "Controls with an empty name: ${join(", ", local.control_problems.empty_names)}."
  }

  precondition {
    condition     = length(local.control_problems.bad_tag_keys) == 0
    error_message = "Invalid tag keys: ${join("; ", local.control_problems.bad_tag_keys)}. A tag key must start with a letter or number and contain only letters, numbers, '.', '-', '_' and '~'."
  }

  precondition {
    condition     = length(local.control_problems.missing_tags) == 0
    error_message = "Missing required tags: ${join("; ", local.control_problems.missing_tags)}."
  }

  precondition {
    condition     = length(local.control_problems.disallowed_tag_values) == 0
    error_message = "Tag values not allowed: ${join("; ", local.control_problems.disallowed_tag_values)}."
  }

  precondition {
    condition     = length(local.control_problems.filenames_without_prefix) == 0
    error_message = "Control files whose name does not start with the identifier and a hyphen: ${join("; ", local.control_problems.filenames_without_prefix)}. This rule is on because require_filename_prefix is true."
  }

  precondition {
    condition     = length(local.control_problems.missing_descriptions) == 0
    error_message = "Controls without a description: ${join(", ", local.control_problems.missing_descriptions)}. This rule is on because require_description is true."
  }
}

output "files" {
  description = "File name of each control loaded from `controls_dir`, keyed by identifier. Inline controls are not listed."
  value       = local.loadable_files
}
