# Zero-downtime state migration from consul_config_entry_service_intentions
# (and the misspelled module.intetions address) to consul_config_entry.
# Safe to delete once applied.

moved {
  from = module.intetions.consul_config_entry.paseo_relay_defaults
  to   = module.intentions.consul_config_entry.paseo_relay_defaults
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.chromium_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.cloudflared_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.cv_registry_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.cv_registry_web_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.ente_museum_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.ente_web_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.ente_web_shared_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.minio_api_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.minio_console_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.minio_dashboard_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.nats_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.paseo_relay_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.postgres_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.traefik_dashboard_intentions
  lifecycle { destroy = false }
}

removed {
  from = module.intetions.consul_config_entry_service_intentions.traefik_intentions
  lifecycle { destroy = false }
}

import {
  for_each = module.intentions.service_intention_names
  to       = module.intentions.consul_config_entry.service_intentions[each.key]
  id       = "service-intentions/${each.key}"
}
