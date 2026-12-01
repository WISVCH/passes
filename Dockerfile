FROM rust:1.100.1-bookworm@sha256:49b7b30d7c9511319995d1d5f6ad7a1859588064d6d8cb67dac487c548d71d86 AS chef
RUN cargo install --locked cargo-chef --version 0.1.73

WORKDIR /src
FROM chef AS planner
COPY . .
RUN cargo chef prepare --recipe-path recipe.json

FROM chef AS builder
COPY --from=planner /src/recipe.json recipe.json
RUN cargo chef cook --release --recipe-path recipe.json
COPY . .
RUN cargo build --release --locked

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends libssl3 && \
    groupadd --gid 10001 passes && \
    useradd --uid 10001 --gid passes --no-create-home --no-log-init --shell /usr/sbin/nologin passes && \
    rm -rf /var/lib/apt/lists/*

COPY --from=builder --chown=10001:10001 /src/target/release/passes /usr/local/bin/passes
COPY --chown=10001:10001 ./Event.pass /usr/local/bin/Event.pass

USER 10001:10001
ENTRYPOINT ["/usr/local/bin/passes"]
