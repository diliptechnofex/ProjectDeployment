#!/usr/bin/env bash
set -euo pipefail

IMAGE_NAME="${IMAGE_NAME:-aks-cicd-demo:local}"

docker build \
  --file src/AksCicdDemo.Api/Dockerfile \
  --tag "${IMAGE_NAME}" \
  .

docker run --rm \
  --name aks-cicd-demo \
  --publish 8080:8080 \
  --env APP_MESSAGE="Hello from local Docker" \
  "${IMAGE_NAME}"
