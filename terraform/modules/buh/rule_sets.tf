locals {
  default_rule_sets = {
    youtube = {
      name                  = "YouTube"
      description           = "YouTube domains synced from MetaCubeX GeoSite."
      kind                  = "synced"
      url                   = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/youtube.yaml"
      format                = "mihomo"
      refresh_interval_secs = 86400
      geo_alias_kind        = "geosite"
      geo_alias_tag         = "youtube"
    }

    telegram-domains = {
      name                  = "Telegram Domains"
      description           = "Telegram services and web domains synced from MetaCubeX."
      kind                  = "synced"
      url                   = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/telegram.yaml"
      format                = "mihomo"
      refresh_interval_secs = 86400
      geo_alias_kind        = "geosite"
      geo_alias_tag         = "telegram"
    }

    telegram-ips = {
      name                  = "Telegram IP Ranges"
      description           = "Telegram data-center IP ranges synced from MetaCubeX."
      kind                  = "synced"
      url                   = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geoip/telegram.yaml"
      format                = "mihomo"
      refresh_interval_secs = 86400
      geo_alias_kind        = "geoip"
      geo_alias_tag         = "telegram"
    }

    geosite-cn = {
      name                  = "China Domains"
      description           = "China domains synced from MetaCubeX."
      kind                  = "synced"
      url                   = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/cn.yaml"
      format                = "mihomo"
      refresh_interval_secs = 86400
      geo_alias_kind        = "geosite"
      geo_alias_tag         = "cn"
    }

    geoip-cn = {
      name                  = "China IP Ranges"
      description           = "China ip ranges synced from MetaCubeX."
      kind                  = "synced"
      url                   = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geoip/cn.yaml"
      format                = "mihomo"
      refresh_interval_secs = 86400
      geo_alias_kind        = "geoip"
      geo_alias_tag         = "cn"
    }

    geosite-ru = {
      name                  = "Russia Domains (GeoSite)"
      description           = "Russian services, banks, and domestic domains synced from MetaCubeX GeoSite."
      kind                  = "synced"
      url                   = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-ru.yaml"
      format                = "mihomo"
      refresh_interval_secs = 86400
      geo_alias_kind        = "geosite"
      geo_alias_tag         = "category-ru"
    }

    geoip-ru = {
      name                  = "Russia IP Ranges (GeoIP)"
      description           = "Russian IP CIDRs synced from MetaCubeX GeoIP."
      kind                  = "synced"
      url                   = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geoip/ru.yaml"
      format                = "mihomo"
      refresh_interval_secs = 86400
      geo_alias_kind        = "geoip"
      geo_alias_tag         = "ru"
    }
  }
}

resource "buh_rule_set" "default" {
  for_each = local.default_rule_sets

  slug                  = each.key
  name                  = each.value.name
  description           = each.value.description
  kind                  = each.value.kind
  url                   = each.value.url
  format                = each.value.format
  refresh_interval_secs = each.value.refresh_interval_secs
  geo_alias_kind        = each.value.geo_alias_kind
  geo_alias_tag         = each.value.geo_alias_tag
}

resource "buh_rule_set" "extra" {
  for_each = var.extra_rule_sets

  slug                  = each.key
  name                  = each.value.name
  description           = each.value.description
  kind                  = each.value.kind
  rules_dsl             = each.value.rules_dsl
  url                   = each.value.url
  format                = each.value.format
  refresh_interval_secs = each.value.refresh_interval_secs
  geo_alias_kind        = each.value.geo_alias_kind
  geo_alias_tag         = each.value.geo_alias_tag
}
