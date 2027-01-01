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

  # yamldecode rewrites a bare date or timestamp: 2026-06-30 becomes
  # 2026-06-30T00:00:00Z, also a string. For files with such a value, decode
  # again with a prefix that keeps dates as text. A value written as it was
  # loaded differs only by that prefix.
  date_search = "/([0-9]{4}-[0-9]{1,2}-[0-9]{1,2})/"
  timestamp   = "^[0-9]{4}-[0-9]{2}-[0-9]{2}T"
  marked_docs = {
    for f, doc in local.control_docs : f => try(
      yamldecode(replace(file("${var.controls_dir}/${f}"), local.date_search, "D$1")), null
    ) if can(regex("[0-9]{4}-[0-9]{2}-[0-9]{2}T", jsonencode(doc)))
  }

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
        [for field in ["name", "description"] : field if
          can(regex(local.timestamp, doc[field])) && try(local.marked_docs[f][field] != replace(doc[field], local.date_search, "D$1"), true)
        ],
        flatten([
          for section in ["links", "tags"] : tolist(
            try(doc[section], null) == null ? [] :
            !can(keys(doc[section])) ? [section] :
            [for k, v in doc[section] : "${section}.${k}" if
              !startswith(jsonencode(v), "\"") || (
                (can(regex(local.timestamp, k)) || can(regex(local.timestamp, v))) &&
                try(local.marked_docs[f][section][replace(k, local.date_search, "D$1")] != replace(v, local.date_search, "D$1"), true)
              )
            ]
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

  # The pattern the provider enforces on an identifier.
  identifier_pattern = "^[a-zA-Z0-9][a-zA-Z0-9._~-]*$"

  # The pattern Kosli enforces on a tag key.
  tag_key_pattern = "^[a-zA-Z0-9][a-zA-Z0-9._~-]*$"

  # Every identifier in use, in files and inline, grouped without regard to
  # case. Kosli compares identifiers that way, so CTRL-001 and ctrl-001 are one
  # control there. An identifier in a file is shown with its file names.
  identifiers_by_lowercase = {
    for id in distinct(concat(keys(local.files_by_identifier), keys(var.controls))) :
    lower(id) => (
      contains(keys(local.files_by_identifier), id) ? "${id} (${join(", ", local.files_by_identifier[id])})" : id
    )...
  }

  # How a message names a control: its identifier, and its file when it has one.
  control_labels = {
    for id, c in local.controls : id => (
      contains(keys(local.loadable_files), id) && !contains(keys(var.controls), id) ? "${id} (${local.loadable_files[id]})" : id
    )
  }

  # Each control's tags as the provider gets them, with common_tags merged in.
  effective_tags = { for id, c in local.controls : id => merge(var.common_tags, c.tags) }

  # One list per rule, over every control wherever it comes from.
  control_problems = {
    bad_identifiers = [
      for id, c in local.controls : local.control_labels[id] if !can(regex(local.identifier_pattern, id))
    ]
    empty_names = [for id, c in local.controls : local.control_labels[id] if trimspace(coalesce(c.name, " ")) == ""]
    missing_tags = flatten([
      for id, tags in local.effective_tags : [
        for k in var.required_tag_keys : "${local.control_labels[id]} has no '${k}'" if !contains(keys(tags), k)
      ]
    ])
    disallowed_tag_values = flatten([
      for id, tags in local.effective_tags : [
        for k, allowed in var.allowed_tag_values :
        "${local.control_labels[id]} has ${k} = '${tags[k]}', allowed: ${join(", ", allowed)}"
        if contains(keys(tags), k) && !contains(allowed, lookup(tags, k, ""))
      ]
    ])
    identifiers_differing_in_case = [
      for lowercase, labels in local.identifiers_by_lowercase : join(" and ", labels) if length(labels) > 1
    ]
    bad_tag_keys = concat(
      [for k in keys(var.common_tags) : "common_tags has '${k}'" if !can(regex(local.tag_key_pattern, k))],
      flatten([
        for id, c in local.controls : [
          for k in keys(c.tags) : "${local.control_labels[id]} has '${k}'" if !can(regex(local.tag_key_pattern, k))
        ]
      ])
    )
    # Every file with an identifier is checked, also one that fails another check.
    filenames_without_prefix = !var.require_filename_prefix ? [] : flatten([
      for id, files in local.files_by_identifier : [
        for f in files : "${f} (expected ${id}-...)" if !startswith(f, "${id}-")
      ]
    ])
    missing_descriptions = !var.require_description ? [] : [
      for id, c in local.controls : local.control_labels[id] if trimspace(coalesce(c.description, " ")) == ""
    ]
  }
}

resource "kosli_control" "this" {
  # A control with a bad identifier or a null name is left out here. The plan
  # is rejected for it by a precondition on the controls output, with a message
  # that names every offender. Planning it as well would add the provider's own
  # error for the same problem.
  for_each = {
    for id, c in local.controls : id => c if can(regex(local.identifier_pattern, id)) && c.name != null
  }

  identifier  = each.key
  name        = each.value.name
  description = each.value.description
  links       = length(each.value.links) > 0 ? each.value.links : null
  tags        = merge(var.common_tags, each.value.tags)
}
