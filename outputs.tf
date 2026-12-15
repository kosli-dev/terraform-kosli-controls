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
}

output "files" {
  description = "File name of each control loaded from `controls_dir`, keyed by identifier. Inline controls are not listed."
  value       = { for f, doc in local.control_docs : doc.identifier => f }
}
