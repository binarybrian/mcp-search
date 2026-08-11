# mcp-search

SearXNG MCP search server for llama.cpp Web UI. Runs as a TrueNAS SCALE
custom app, providing a `web_search` tool over the Model Context Protocol
(MCP) that the llama.cpp Web UI can use for internet search.

## Architecture

```
llama.cpp Web UI (browser)
  -> llama-server :30084 (/cors-proxy)
    -> mcp-search :30054 (/mcp)
      -> SearXNG :30053 (/search)
        -> Bing + Mojeek + Wikipedia
```

The browser-based Web UI can't reach the MCP server directly (CORS), so
requests are routed through llama-server's CORS proxy (`--agent` or
`--ui-mcp-proxy` flag). The MCP server exposes a single `web_search`
tool that proxies queries to the SearXNG instance.

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `TRANSPORT` | `streamable-http` | MCP transport type |
| `HOST` | `0.0.0.0` | Bind address |
| `PORT` | `8000` | Listen port (mapped to 30054 on TrueNAS) |
| `SEARXNG_URL` | `http://192.168.2.1:30053` | SearXNG instance URL |
| `USE_RANDOM_INSTANCE` | `false` | Use a random public SearXNG instance |
| `MCP_TOOL_MODE` | `condensed` | Tool surface: single `web_search` tool |

## Deploy on TrueNAS Scale

### Step 1: Build & push the Docker image

```bash
./build.sh
```

Or let GitHub Actions handle it on push to `main`.

### Step 2: Install via YAML

1. Go to **Apps -> Discover** in TrueNAS.
2. Click **Custom App** -> **Install via YAML**.
3. Paste the contents of `docker-compose.yml`.
4. Click **Install**.

The app will be available at `http://192.168.2.1:30054/mcp`.

### Step 3: Configure in llama.cpp Web UI

1. Open `http://192.168.2.1:30084/#/mcp-servers`.
2. Add a new MCP server:

```json
[
  {
    "id": "searxng",
    "enabled": true,
    "name": "SearXNG Search",
    "url": "http://192.168.2.1:30054/mcp",
    "useProxy": true
  }
]
```

3. The `useProxy: true` routes requests through llama-server's CORS proxy.
4. The LLM now has a `web_search` tool available. Remove any curl-based
   search hacks from the system prompt.

## Health Check

```bash
curl -s http://192.168.2.1:30054/health
# {"status":"ok","server":"SearXNGMCP"}
```

## Build

```bash
./build.sh           # build + push to GHCR
./build.sh --local   # build locally only
```