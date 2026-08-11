# mcp-search

SearXNG MCP search server for llama.cpp Web UI. Runs as a TrueNAS SCALE
custom app, providing web search and URL reading tools over the Model
Context Protocol (MCP).

Uses [mcp-searxng](https://github.com/ihor-sokoliuk/mcp-searxng) by
Ihor Sokoliuk.

## Architecture

```
llama.cpp Web UI (browser)
  -> llama-server :30084 (/cors-proxy)
    -> mcp-search :30054 (/mcp)
      -> SearXNG :30053 (/search)
        -> Bing + Mojeek + Yandex + Wikipedia (direct)
        -> DuckDuckGo + Google + Brave (via PIA VPN proxy)
      -> FlareSolverr :30098 (Cloudflare bypass for web_url_read)
      -> Gluetun :30100 (PIA VPN HTTP proxy for blocked engines)
```

The browser-based Web UI can't reach the MCP server directly (CORS), so
requests are routed through llama-server's CORS proxy (`--agent` or
`--ui-mcp-proxy` flag).

## MCP Tools

| Tool | Purpose |
|------|---------|
| `searxng_web_search` | Web search with pagination, time range, language, categories, engines, num_results |
| `searxng_search_suggestions` | Autocomplete suggestions for refining queries |
| `searxng_instance_info` | Discover categories/engines from SearXNG |
| `web_url_read` | Read URL content as markdown (HTML, JSON, PDF) |

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `MCP_HTTP_PORT` | `3000` | Internal listen port |
| `MCP_HTTP_HOST` | `0.0.0.0` | Bind address |
| `SEARXNG_URL` | (required) | SearXNG instance URL |
| `SEARXNG_MAX_RESULTS` | `20` | Max results per search (set to 10) |
| `FLARESOLVERR_URL` | (unset) | FlareSolverr URL for Cloudflare bypass (set to http://192.168.2.1:30098) |

See [CONFIGURATION.md](https://github.com/ihor-sokoliuk/mcp-searxng/blob/main/CONFIGURATION.md) for the full list.

## Deploy on TrueNAS Scale

1. Go to **Apps -> Discover** in TrueNAS.
2. Click **Custom App** -> **Install via YAML**.
3. Paste the contents of `docker-compose.yml`.
4. Click **Install**.

The app will be available at `http://192.168.2.1:30054/mcp`.

## Configure in llama.cpp Web UI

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
4. The LLM now has `searxng_web_search`, `searxng_search_suggestions`,
   `searxng_instance_info`, and `web_url_read` tools available.

## Health Check

```bash
curl -s http://192.168.2.1:30054/health
```

## FlareSolverr

FlareSolverr runs as a separate TrueNAS app (port 30098) and is used by
`web_url_read` to bypass Cloudflare challenges on protected pages. When
mcp-searxng encounters a Cloudflare challenge, it asks FlareSolverr to
solve it in a headless browser, then uses the resulting cookies to fetch
the page content.

No extra configuration needed beyond setting `FLARESOLVERR_URL` in the
docker-compose environment.

## Gluetun (PIA VPN Proxy)

Gluetun runs as a TrueNAS custom app (port 30100 HTTP proxy, 30099 SOCKS5)
and routes SearXNG's traffic to Google, DuckDuckGo, and Brave through a PIA
VPN connection (California). This bypasses IP-based CAPTCHA blocks on those
engines. Bing, Yandex, Mojeek, and Wikipedia use direct connections (no
proxy) to avoid unnecessary latency.

SearXNG's `settings.yml` configures per-engine proxies:

```yaml
outgoing:
  proxies:
    "*://www.google.com/*":
      - http://192.168.2.1:30100
    "*://duckduckgo.com/*":
      - http://192.168.2.1:30100
    "*://search.brave.com/*":
      - http://192.168.2.1:30100
```

Engines also have `retry_on_http_error: [403, 429]` to retry through the
proxy on blocks. Suspension timers are reduced (CAPTCHA: 5min, Cloudflare:
1hr) so engines retry sooner after a block.