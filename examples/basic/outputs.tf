output "identifiers" {
  description = "Identifiers of every control this configuration manages, sorted."
  value       = module.controls.identifiers
}

output "versions" {
  description = "Control version in Kosli, keyed by identifier."
  value       = module.controls.versions
}

output "files" {
  description = "File name of each control, keyed by identifier."
  value       = module.controls.files
}
