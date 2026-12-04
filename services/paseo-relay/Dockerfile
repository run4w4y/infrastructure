FROM hexpm/elixir:1.20.2-erlang-29.0.2-debian-bookworm-20260623-slim@sha256:2f7018f129c268e439a4e4054d9487a85ad4c2f05141e9347a4442e8a4b3712c AS build
WORKDIR /app
ENV MIX_ENV=prod ERL_FLAGS="+S 2:2 +SDcpu 1 +SDio 1 +A 4"
COPY mix.exs mix.lock ./
RUN mix local.hex --force && mix local.rebar --force && mix deps.get --only prod
COPY config config
COPY lib lib
RUN mix compile && mix release

FROM debian:bookworm-slim@sha256:7ff6ba31527b9e336162fa061746c366c4b2032f4d2cff2078bea43f78efe3f8
RUN apt-get update && apt-get install -y --no-install-recommends libstdc++6 libsctp1 openssl ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /app/_build/prod/rel/paseo_relay ./
ENV HOME=/tmp PASEO_RELAY_HOST=127.0.0.1 PASEO_RELAY_PORT=4000 PASEO_RELAY_DRAIN=false ERL_FLAGS="+S 2:2 +SDcpu 1 +SDio 1 +A 4"
USER 65534:65534
EXPOSE 4000
LABEL org.opencontainers.image.source="https://github.com/getpaseo/paseo-relay" org.opencontainers.image.revision="51960c8a6f0b885dc26a090a967728ea086c801e"
ENTRYPOINT ["/app/bin/paseo_relay"]
CMD ["start"]
