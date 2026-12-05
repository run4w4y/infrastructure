# Environment sizing for the ente-web Nomad Pack.
# docker_image_*, primary_domain, and optional registry auth are supplied at deploy time.
job_name           = "ente-web"
count              = 1
cpu                = 20
memory             = 128
gateway_cpu        = 20
gateway_memory     = 32
sidecar_cpu        = 50
sidecar_memory     = 64
sidecar_memory_max = 128
