resource "kosli_control" "this" {
  for_each = var.controls

  identifier  = each.key
  name        = each.value.name
  description = each.value.description
  links       = length(each.value.links) > 0 ? each.value.links : null
  tags        = merge(var.common_tags, each.value.tags)
}
