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

variable "require_filename_prefix" {
  description = "When true, the name of each control file must start with the control's identifier and a hyphen, for example `CTRL-001-code-review.yaml` for `CTRL-001`. Inline controls have no file name and are not affected."
  type        = bool
  default     = false
  nullable    = false
}

variable "require_description" {
  description = "When true, every control must have a description that is not empty, whether it comes from a file or from the inline map."
  type        = bool
  default     = false
  nullable    = false
}
