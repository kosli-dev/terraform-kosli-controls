output "versions" {
  description = "Control version in Kosli, keyed by identifier. Kosli increments it on every update."
  value       = { for id, c in kosli_control.this : id => c.version }
}

output "identifiers" {
  description = "Identifiers of every control this module manages, sorted."
  value       = sort(keys(kosli_control.this))
}

output "controls" {
  description = "Every control this module manages, from files and from the inline map, keyed by identifier. Each has `name`, `description`, `links` and `tags` as written, before `common_tags` are merged in."
  value       = local.controls

  # The checks on the control files live here. An output is evaluated once per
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
    error_message = "Control files with a value that is not a string: ${join("; ", local.file_problems.not_strings)}. `description` and every value under `links` and `tags` must be a string, and `links` and `tags` must be mappings. Quote numbers and booleans: YAML reads an unquoted 1.10 as the number 1.1."
  }

  precondition {
    condition     = length(local.file_problems.duplicate_in_files) == 0
    error_message = "Identifiers used by more than one control file: ${join("; ", local.file_problems.duplicate_in_files)}."
  }

  precondition {
    condition     = length(local.file_problems.duplicate_inline) == 0
    error_message = "Identifiers used by a control file and by the inline `controls` map: ${join("; ", local.file_problems.duplicate_inline)}. Keep each control in one place."
  }
}

output "files" {
  description = "File name of each control loaded from `controls_dir`, keyed by identifier. Inline controls are not listed."
  value       = local.loadable_files
}
