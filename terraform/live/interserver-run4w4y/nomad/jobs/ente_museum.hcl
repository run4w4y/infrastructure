locals {
  config = {
    cpu            = 400
    memory         = 512
    count          = 1
    primary_domain = get_env("DOMAIN_NAME")
    admin_user_id  = tonumber(get_env("ENTE_ADMIN_USER_ID"))
  }
}
