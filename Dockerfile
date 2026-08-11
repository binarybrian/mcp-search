FROM python:3.12-slim

RUN pip install --no-cache-dir "searxng-mcp[mcp]"

COPY entrypoint.sh /app/entrypoint.sh
RUN chmod +x /app/entrypoint.sh

EXPOSE 8000

ENTRYPOINT ["/app/entrypoint.sh"]