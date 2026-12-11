data "buh_nodes" "current" {}

resource "buh_node_override" "this" {
  for_each = var.node_overrides

  node_id  = each.key
  enabled  = each.value.enabled
  code     = each.value.code
  label    = each.value.label
  address  = each.value.address
  xray     = each.value.xray
  hysteria = each.value.hysteria
}
