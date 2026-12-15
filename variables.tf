variable "controls" {
  description = "Controls to manage, keyed by identifier. The identifier is the key, never a field."
  type = map(object({
    name        = string
    description = optional(string)
    links       = optional(map(string), {})
    tags        = optional(map(string), {})
  }))

  # Same pattern the provider enforces, checked here so a bad key fails before
  # any resource is planned and the message names every offender at once.
  validation {
    condition = alltrue([
      for id in keys(var.controls) : can(regex("^[a-zA-Z0-9][a-zA-Z0-9._~-]*$", id))
    ])
    error_message = "Invalid control identifiers: ${join(", ", [for id in keys(var.controls) : id if !can(regex("^[a-zA-Z0-9][a-zA-Z0-9._~-]*$", id))])}. An identifier must start with a letter or number and contain only letters, numbers, '.', '-', '_' and '~'."
  }

  validation {
    condition     = alltrue([for id, c in var.controls : trimspace(c.name) != ""])
    error_message = "Controls with an empty name: ${join(", ", [for id, c in var.controls : id if trimspace(c.name) == ""])}."
  }

  validation {
    condition = alltrue(flatten([
      for id, c in var.controls : [
        for k in var.required_tag_keys : contains(keys(merge(var.common_tags, c.tags)), k)
      ]
    ]))
    error_message = "Missing required tags: ${join("; ", flatten([
      for id, c in var.controls : [
        for k in var.required_tag_keys : "${id} has no '${k}'" if !contains(keys(merge(var.common_tags, c.tags)), k)
      ]
    ]))}."
  }

  validation {
    condition = alltrue(flatten([
      for id, c in var.controls : [
        for k, allowed in var.allowed_tag_values : contains(allowed, merge(var.common_tags, c.tags)[k]) if contains(keys(merge(var.common_tags, c.tags)), k)
      ]
    ]))
    error_message = "Tag values not allowed: ${join("; ", flatten([
      for id, c in var.controls : [
        for k, allowed in var.allowed_tag_values : "${id} has ${k} = '${merge(var.common_tags, c.tags)[k]}', allowed: ${join(", ", allowed)}" if contains(keys(merge(var.common_tags, c.tags)), k) && !contains(allowed, lookup(merge(var.common_tags, c.tags), k, ""))
      ]
    ]))}."
  }
}

variable "common_tags" {
  description = "Tags added to every control. A control's own tags win on a key clash."
  type        = map(string)
  default     = {}
}

variable "required_tag_keys" {
  description = "Tag keys every control must carry, after common_tags are merged in."
  type        = list(string)
  default     = []
}

variable "allowed_tag_values" {
  description = "Allowed values per tag key. A key listed here is checked only when a control carries it; use required_tag_keys to make it mandatory."
  type        = map(list(string))
  default     = {}
}
