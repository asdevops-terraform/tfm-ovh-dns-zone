locals {
  records    = concat(var.records, try(jsondecode(var.records_jsonencoded), []))
  recordsets = { for rs in local.records : "${rs.subdomain}-${rs.fieldtype}-${try(rs.priority, 0)}" => rs }
}

resource "ovh_domain_zone_record" "this" {
  for_each = local.recordsets

  zone      = var.zone
  subdomain = each.value.subdomain
  fieldtype = each.value.fieldtype
  target    = each.value.target
  ttl       = each.value.ttl
}

resource "ovh_domain_name_servers" "this" {
  count  = length(local.server_list) > 0 ? 1 : 0
  domain = var.zone

  dynamic "servers" {
    for_each = local.server_list
    content {
      host = servers.value.host
      ip   = servers.value.ip # null → argument pominięty (opcjonalny)
    }
  }
}
