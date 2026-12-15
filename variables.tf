variable "controls_dir" {
  description = "Directory of control files, one control per file. Only `*.yaml` and `*.yml` files at the top level are read; subdirectories are ignored. Pass an absolute path such as `\"$${path.module}/controls\"`, because a relative path resolves against the working directory, not against the calling module. Leave unset to manage only the inline `controls`. When set, the directory must hold at least one control file."
  type        = string
  default     = null

  # fileset() returns nothing for a directory that does not exist, and zero
  # files would plan every file-loaded control for removal. So a path with no
  # control files is rejected. The check lists the files itself: a validation
  # cannot read a local that is built from its own variable.
  validation {
    condition     = var.controls_dir == null ? true : length(fileset(var.controls_dir, "*.{yaml,yml}")) > 0
    error_message = "No control files found in controls_dir (\"${var.controls_dir == null ? "" : var.controls_dir}\"). Either the path is wrong, or the directory has no *.yaml or *.yml file at its top level. A relative path resolves against the working directory, so pass \"$${path.module}/controls\". To manage only inline controls, leave controls_dir unset."
  }
}

variable "controls" {
  description = "Controls given inline, keyed by identifier. The identifier is the key, never a field. Merged with the controls loaded from `controls_dir`. An identifier must not appear both here and in a control file."
  type = map(object({
    name        = string
    description = optional(string)
    links       = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default  = {}
  nullable = false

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
  nullable    = false
}

variable "required_tag_keys" {
  description = "Tag keys every control must carry, after common_tags are merged in."
  type        = list(string)
  default     = []
  nullable    = false
}

variable "allowed_tag_values" {
  description = "Allowed values per tag key. A key listed here is checked only when a control carries it; use required_tag_keys to make it mandatory."
  type        = map(list(string))
  default     = {}
  nullable    = false
}
