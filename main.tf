locals {
  # Control files at the top level of controls_dir. Subdirectories are not read.
  control_files = var.controls_dir == null ? toset([]) : fileset(var.controls_dir, "*.{yaml,yml}")

  # Each file decoded, keyed by file name. The decoder is picked by extension:
  # another format adds one case here and one pattern to the fileset above.
  control_docs = {
    for f in local.control_files : f => (
      endswith(f, ".yaml") ? yamldecode(file("${var.controls_dir}/${f}")) :
      endswith(f, ".yml") ? yamldecode(file("${var.controls_dir}/${f}")) :
      null
    )
  }

  # File controls keyed by identifier, in the same shape as var.controls.
  # merge() skips a null argument, so a file without links or tags gets an empty map.
  file_controls = {
    for f, doc in local.control_docs : doc.identifier => {
      name        = doc.name
      description = try(doc.description, null)
      links       = tomap(merge({}, try(doc.links, null)))
      tags        = tomap(merge({}, try(doc.tags, null)))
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
