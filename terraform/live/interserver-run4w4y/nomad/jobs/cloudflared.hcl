locals {
  config = {
    cpu        = 100
    memory     = 128
    account_id = get_env("CF_ACCOUNT_ID")
    count      = 1
  }
}
