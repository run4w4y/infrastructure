locals {
  default_bundles = {
    private-lan = {
      name        = "Private & Local LAN"
      description = "Always bypass tunnel for RFC1918, loopback, CGNAT, and local mDNS/LAN domains."
      rules_dsl   = file("${path.module}/rules/private-lan.buh")
    }

    cluster-infra = {
      name        = "Cluster & Infrastructure"
      description = "Keep SSH direct; route Paseo, its relay, and HashiCorp tooling through the tunnel."
      rules_dsl = templatefile("${path.module}/rules/cluster-infra.buh.tftpl", {
        primary_domain = var.primary_domain
      })
    }

    ai-dev = {
      name        = "AI & Developer Tools"
      description = "OpenAI/ChatGPT, Anthropic/Claude, Google Gemini/DeepMind/Cloud Code, Exa, and coding assistants."
      rules_dsl   = file("${path.module}/rules/ai-dev.buh")
    }

    games-pc = {
      name        = "PC Games (high-latency)"
      description = ""
      rules_dsl   = file("${path.module}/rules/games-pc.buh")
    }

    media-social = {
      name        = "YouTube, Discord & Social"
      description = "YouTube, Telegram (domains and data-center IPs), Discord, Instagram, X/Twitter, LinkedIn, and Spotify."
      rules_dsl   = file("${path.module}/rules/media-social.buh")
    }

    cn-direct = {
      name        = "China Direct"
      description = "Bypass the personal proxy for Chinese domains and domestic IP ranges."
      rules_dsl   = file("${path.module}/rules/cn-direct.buh")
    }

    ru-direct = {
      name        = "Russia Direct"
      description = "Keep Russian services, banks, and domestic IP space direct (for ru-bypass profiles)."
      rules_dsl   = file("${path.module}/rules/ru-direct.buh")
    }
  }

  extra_bundles_raw = (
    nonsensitive(trimspace(var.extra_bundles_json)) == "" ||
    nonsensitive(trimspace(var.extra_bundles_json)) == "TODO_FILL_ME"
  ) ? [] : jsondecode(var.extra_bundles_json)

  extra_bundles = {
    for bundle in local.extra_bundles_raw :
    bundle.slug => {
      name        = bundle.name
      description = try(bundle.description, "")
      rules_dsl   = bundle.rules_dsl
    }
  }
}

resource "buh_rule_bundle" "default" {
  for_each = local.default_bundles

  slug        = each.key
  name        = each.value.name
  description = each.value.description
  rules_dsl   = each.value.rules_dsl

  depends_on = [
    buh_rule_set.default,
    buh_rule_set.extra,
  ]
}

# Private bundles injected from Infisical (BUH_EXTRA_BUNDLES_JSON).
# Only bundle slugs are exposed to for_each so private rules stay sensitive in plans.
resource "buh_rule_bundle" "extra" {
  for_each = toset(nonsensitive(keys(local.extra_bundles)))

  slug        = each.key
  name        = local.extra_bundles[each.key].name
  description = local.extra_bundles[each.key].description
  rules_dsl   = local.extra_bundles[each.key].rules_dsl

  depends_on = [
    buh_rule_set.default,
    buh_rule_set.extra,
    buh_rule_bundle.default,
  ]
}
