locals {
  # Control files at the top level of controls_dir. Subdirectories are not read.
  control_files = var.controls_dir == null ? toset([]) : fileset(var.controls_dir, "*.{yaml,yml}")

  # Each file decoded, keyed by file name. The decoder is picked by extension:
  # another format adds one case here and one pattern to the fileset above.
  # A file that cannot be read or parsed decodes to null, so that it reaches a
  # check below instead of stopping the plan here with an error that does not
  # name it.
  control_docs = {
    for f in local.control_files : f => try(
      endswith(f, ".yaml") ? yamldecode(file("${var.controls_dir}/${f}")) :
      endswith(f, ".yml") ? yamldecode(file("${var.controls_dir}/${f}")) :
      null,
      null
    )
  }

  control_file_keys = ["identifier", "name", "description", "links", "tags"]

  # What each file holds, worked out without ever failing. A value counts as a
  # string when its JSON form starts with a quote: YAML reads an unquoted 1.10
  # as the number 1.1, and Terraform would convert that to "1.1" without a word.
  file_facts = {
    for f, doc in local.control_docs : f => {
      is_mapping   = can(keys(doc))
      unknown_keys = [for k in try(keys(doc), []) : k if !contains(local.control_file_keys, k)]
      identifier   = try(startswith(jsonencode(doc.identifier), "\"") ? doc.identifier : null, null)
      name         = try(startswith(jsonencode(doc.name), "\"") ? doc.name : null, null)
      not_strings = concat(
        try(doc.description == null || startswith(jsonencode(doc.description), "\""), true) ? [] : ["description"],
        flatten([
          for section in ["links", "tags"] : tolist(
            try(doc[section], null) == null ? [] :
            !can(keys(doc[section])) ? [section] :
            [for k, v in doc[section] : "${section}.${k}" if !startswith(jsonencode(v), "\"")]
          )
        ])
      )
    }
  }

  # File names per identifier. More than one file name is a duplicate.
  files_by_identifier = {
    for f, facts in local.file_facts : facts.identifier => f... if facts.identifier != null
  }

  # One list per check. Each entry names the file.
  file_problems = {
    not_a_mapping = [for f, facts in local.file_facts : f if !facts.is_mapping]
    unknown_keys = [
      for f, facts in local.file_facts : "${f} (${join(", ", facts.unknown_keys)})" if length(facts.unknown_keys) > 0
    ]
    no_identifier = [for f, facts in local.file_facts : f if facts.is_mapping && facts.identifier == null]
    no_name       = [for f, facts in local.file_facts : f if facts.is_mapping && facts.name == null]
    not_strings = [
      for f, facts in local.file_facts : "${f} (${join(", ", facts.not_strings)})" if length(facts.not_strings) > 0
    ]
    duplicate_in_files = [
      for id, files in local.files_by_identifier : "${id} (${join(", ", files)})" if length(files) > 1
    ]
    duplicate_inline = [
      for id, files in local.files_by_identifier : "${id} (${join(", ", files)})" if contains(keys(var.controls), id)
    ]
  }

  # Files with nothing wrong inside them. Only these become controls, so the
  # expressions below never meet a missing key or a value of the wrong type.
  loadable_files = {
    for id, files in local.files_by_identifier : id => files[0] if alltrue([
      local.file_facts[files[0]].name != null,
      length(local.file_facts[files[0]].unknown_keys) == 0,
      length(local.file_facts[files[0]].not_strings) == 0,
    ])
  }

  # File controls keyed by identifier, in the same shape as var.controls.
  # merge() skips a null argument, so a file without links or tags gets an empty map.
  file_controls = {
    for id, f in local.loadable_files : id => {
      name        = local.control_docs[f].name
      description = try(local.control_docs[f].description, null)
      links       = tomap(merge({}, try(local.control_docs[f].links, null)))
      tags        = tomap(merge({}, try(local.control_docs[f].tags, null)))
    }
  }

  # Every control this module manages, from files and from the inline map.
  controls = merge(local.file_controls, var.controls)
}

resource "kosli_control" "this" {
  for_each = local.controls

  identifier  = each.key
  name        = each.value.name
  description = each.value.description
  links       = length(each.value.links) > 0 ? each.value.links : null
  tags        = merge(var.common_tags, each.value.tags)
}
