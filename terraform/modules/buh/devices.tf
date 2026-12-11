resource "buh_device" "this" {
  for_each = var.devices

  name          = each.key
  enabled       = each.value.enabled
  preset        = each.value.preset
  client_format = each.value.client_format
  node_ids      = each.value.node_ids
  rules_dsl     = each.value.rules_dsl
  note          = each.value.note

  depends_on = [
    buh_rule_set.default,
    buh_rule_set.extra,
    buh_rule_bundle.default,
    buh_rule_bundle.extra,
    buh_node_override.this,
  ]
}
