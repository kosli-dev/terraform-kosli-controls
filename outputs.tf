output "versions" {
  description = "Control version in Kosli, keyed by identifier. Kosli increments it on every update."
  value       = { for id, c in kosli_control.this : id => c.version }
}

output "identifiers" {
  description = "Identifiers of every control this module manages, sorted."
  value       = sort(keys(kosli_control.this))
}
