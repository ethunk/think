# Multi-stage production Dockerfile for Think (Phoenix + LiveView)
# Builds a self-contained OTP release with no database dependencies.

ARG ELIXIR_IMAGE=elixir:1.18-slim
ARG RUNNER_IMAGE=debian:trixie-slim

FROM ${ELIXIR_IMAGE} AS builder

# Install build dependencies (ca-certificates required for Hex/OTP TLS)
RUN apt-get update -y && \
    apt-get install -y --no-install-recommends build-essential git ca-certificates curl && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install hex + rebar
RUN mix local.hex --force && \
    mix local.rebar --force

ENV MIX_ENV=prod

# Install and compile dependencies first for better layer caching
COPY mix.exs mix.lock ./
RUN mix deps.get --only $MIX_ENV
RUN mkdir config

# Copy compile-time config files before compiling dependencies
COPY config/config.exs config/${MIX_ENV}.exs config/
RUN mix deps.compile

# Download standalone Tailwind binary via curl to avoid OTP :httpc TLS chain quirks
# on GitHub releases, and run assets.setup before copying essays for better caching.
ARG TARGETARCH
RUN TAILWIND_ARCH=$([ "$TARGETARCH" = "arm64" ] && echo "arm64" || echo "x64") && \
    mkdir -p _build && \
    curl -fsSL "https://github.com/tailwindlabs/tailwindcss/releases/download/v4.3.3/tailwindcss-linux-${TAILWIND_ARCH}" \
      -o "_build/tailwind-linux-${TAILWIND_ARCH}-4.3.3" && \
    chmod +x "_build/tailwind-linux-${TAILWIND_ARCH}-4.3.3" && \
    mix assets.setup

# Copy application source, essays, and static assets
COPY priv priv
COPY lib lib
COPY assets assets

# Build and minify assets
RUN mix compile
RUN mix assets.deploy

# Copy runtime config and build release
COPY config/runtime.exs config/
RUN mix release

# ---------------------------------------------------------------------------
# Runtime stage
# ---------------------------------------------------------------------------
FROM ${RUNNER_IMAGE} AS runtime

RUN apt-get update -y && \
    apt-get install -y --no-install-recommends libstdc++6 openssl libncurses6 locales ca-certificates curl && \
    rm -rf /var/lib/apt/lists/*

# Set locale to UTF-8 for academic typography and international characters
RUN sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen && locale-gen
ENV LANG=en_US.UTF-8
ENV LANGUAGE=en_US:en
ENV LC_ALL=en_US.UTF-8

WORKDIR /app

# Run as non-root user
RUN useradd --create-home --shell /bin/bash appuser
RUN chown -R appuser:appuser /app

COPY --from=builder --chown=appuser:appuser /app/_build/prod/rel/think ./

USER appuser

ENV MIX_ENV=prod
ENV PHX_SERVER=true
ENV PORT=4000

EXPOSE 4000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD curl -fsS http://localhost:${PORT}/health || exit 1

CMD ["/app/bin/think", "start"]
