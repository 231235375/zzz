# syntax=docker/dockerfile:1

FROM node:24-bookworm-slim AS frontend
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
ENV NODE_OPTIONS=--max-old-space-size=3072

RUN corepack enable && corepack prepare pnpm@10.33.4 --activate

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY apps/nobe_frontend/package.json apps/nobe_frontend/package.json
RUN pnpm install --frozen-lockfile

COPY apps/nobe_frontend apps/nobe_frontend
COPY apps/nobe_backend/src/migration/defaults/i18n apps/nobe_backend/src/migration/defaults/i18n
RUN BUILD_STATIC_EXPORT=true pnpm --filter nobe_frontend build

FROM rust:1-bookworm AS backend-chef
WORKDIR /app
ARG CARGO_CHEF_VERSION=0.1.77

RUN --mount=type=cache,id=nobe-cargo-registry,target=/usr/local/cargo/registry,sharing=locked \
    --mount=type=cache,id=nobe-cargo-git,target=/usr/local/cargo/git,sharing=locked \
    --mount=type=cache,id=nobe-cargo-target,target=/app/target,sharing=locked \
    cargo install cargo-chef --locked --version "${CARGO_CHEF_VERSION}"

FROM backend-chef AS backend-planner
WORKDIR /app
COPY Cargo.toml Cargo.lock ./
COPY apps/nobe_backend apps/nobe_backend
COPY crates crates
RUN cargo chef prepare --recipe-path recipe.json

FROM backend-chef AS backend-deps
WORKDIR /app
ARG RUST_BUILD_PROFILE=release
ARG CARGO_BUILD_JOBS=2
COPY --from=backend-planner /app/recipe.json recipe.json
RUN --mount=type=cache,id=nobe-cargo-registry,target=/usr/local/cargo/registry,sharing=locked \
    --mount=type=cache,id=nobe-cargo-git,target=/usr/local/cargo/git,sharing=locked \
    case "${RUST_BUILD_PROFILE}" in \
        release) cargo chef cook --release --jobs "${CARGO_BUILD_JOBS}" --recipe-path recipe.json --package nobe_backend --package user --bins ;; \
        ci) cargo chef cook --profile ci --jobs "${CARGO_BUILD_JOBS}" --recipe-path recipe.json --package nobe_backend --package user --bins ;; \
        *) echo "Unsupported RUST_BUILD_PROFILE: ${RUST_BUILD_PROFILE}" >&2; exit 1 ;; \
    esac

FROM backend-deps AS backend
WORKDIR /app
ARG RUST_BUILD_PROFILE=release
ARG CARGO_BUILD_JOBS=2
COPY Cargo.toml Cargo.lock ./
COPY apps/nobe_backend apps/nobe_backend
COPY crates crates
COPY --from=frontend /app/apps/nobe_frontend/out apps/nobe_frontend/out

RUN --mount=type=cache,id=nobe-cargo-registry,target=/usr/local/cargo/registry,sharing=locked \
    --mount=type=cache,id=nobe-cargo-git,target=/usr/local/cargo/git,sharing=locked \
    --mount=type=cache,id=nobe-cargo-target,target=/app/target,sharing=locked \
    case "${RUST_BUILD_PROFILE}" in \
        release) profile_args="--release"; profile_dir="release" ;; \
        ci) profile_args="--profile ci"; profile_dir="ci" ;; \
        *) echo "Unsupported RUST_BUILD_PROFILE: ${RUST_BUILD_PROFILE}" >&2; exit 1 ;; \
    esac \
    && cargo build ${profile_args} --jobs "${CARGO_BUILD_JOBS}" --package nobe_backend --package user --bins \
    && mkdir -p /app/dist-bin \
    && cp "target/${profile_dir}/nobe_backend" /app/dist-bin/nobe_backend \
    && cp "target/${profile_dir}/generate_password_hash" /app/dist-bin/generate_password_hash

FROM debian:bookworm-slim AS runtime
WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=backend /app/dist-bin/nobe_backend /usr/local/bin/nobe_backend
COPY --from=backend /app/dist-bin/generate_password_hash /usr/local/bin/generate_password_hash
COPY scripts/docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

EXPOSE 5555
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
