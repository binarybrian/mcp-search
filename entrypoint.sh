#!/usr/bin/env bash
# searxng-mcp entrypoint - launches the MCP server in streamable-http mode.
# All configuration is via environment variables (read by searxng-mcp directly).
set -euo pipefail

HOST="${HOST:-0.0.0.0}"
PORT="${PORT:-8000}"

exec searxng-mcp \
  --transport streamable-http \
  --host "${HOST}" \
  --port "${PORT}"