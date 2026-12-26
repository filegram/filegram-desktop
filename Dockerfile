# Lightweight container for Filegram's stdio MCP server (`filegram --mcp`).
# Uses the prebuilt Linux binary from the matching GitHub Release so directory
# scanners (Glama, MCP registries) can build it in seconds without Rust toolchains.
ARG FILEGRAM_VERSION=0.2.14

FROM debian:bookworm-slim
ARG FILEGRAM_VERSION

LABEL org.opencontainers.image.source="https://github.com/filegram/filegram-desktop" \
      org.opencontainers.image.description="Filegram MCP server: parallel disk space analyzer for AI agents" \
      io.modelcontextprotocol.server.name="io.github.filegram/filegram"

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl xdg-utils \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL "https://github.com/filegram/filegram-desktop/releases/download/v${FILEGRAM_VERSION}/filegram-linux-x86_64" \
        -o /usr/local/bin/filegram \
    && chmod 755 /usr/local/bin/filegram \
    && apt-get purge -y --auto-remove curl \
    && rm -rf /var/lib/apt/lists/*

ENTRYPOINT ["/usr/local/bin/filegram", "--mcp"]
