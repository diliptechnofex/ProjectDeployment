#!/usr/bin/env bash
set -euo pipefail

: "${AZURE_RESOURCE_GROUP:?Set AZURE_RESOURCE_GROUP}"

az group delete \
  --name "${AZURE_RESOURCE_GROUP}" \
  --yes \
  --no-wait

echo "Deletion started for resource group ${AZURE_RESOURCE_GROUP}."
