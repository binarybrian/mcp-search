#!/usr/bin/env bash
# Build and push the mcp-search Docker image to GHCR.
#
# Usage:
#   ./build.sh              # build + push :latest
#   ./build.sh --local       # build locally only (no push)
set -euo pipefail

IMAGE="ghcr.io/binarybrian/mcp-search"
TAG="${TAG:-latest}"
PUSH="--push"

if [[ "${1:-}" == "--local" ]]; then
  PUSH=""
  echo "Building locally (no push)"
fi

docker buildx build \
  --platform linux/amd64 \
  ${PUSH} \
  -t "${IMAGE}:${TAG}" \
  .