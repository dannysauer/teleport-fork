#!/usr/bin/env bash
# Copyright 2025 Danny Sauer and contributors
# SPDX-License-Identifier: Apache-2.0
#
# Package the upstream Teleport Helm charts for this fork's image.
#
# usage: package-helm-charts.sh SOURCE_DIR VERSION IMAGE_REPOSITORY OUTPUT_DIR
#
# SOURCE_DIR is a checkout of the upstream release tag. The checkout's
# values.yaml files are edited in place to point at IMAGE_REPOSITORY, so use a
# throwaway checkout. Every chart in CHARTS must package, or the script fails.

set -euo pipefail

usage="usage: package-helm-charts.sh SOURCE_DIR VERSION IMAGE_REPOSITORY OUTPUT_DIR"
src="${1:?$usage}"
version="${2:?$usage}"
image_repository="${3:?$usage}"
output_dir="${4:?$usage}"

if ! printf '%s' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+([-.+][0-9A-Za-z.-]+)?$'; then
  echo "invalid release version: $version" >&2
  exit 1
fi

CHARTS=(
  teleport-cluster
  teleport-kube-agent
  tbot
  teleport-relay
  event-handler
)
UPSTREAM_IMAGE="public.ecr.aws/gravitational/teleport-distroless"

mkdir -p "$output_dir"
output_dir="$(cd "$output_dir" && pwd)"

for values in \
  "$src/examples/chart/teleport-cluster/values.yaml" \
  "$src/examples/chart/teleport-kube-agent/values.yaml"; do
  if ! grep -qF "$UPSTREAM_IMAGE" "$values"; then
    echo "$values no longer references $UPSTREAM_IMAGE; update this script" >&2
    exit 1
  fi
  sed -i "s|${UPSTREAM_IMAGE}|${image_repository}|g" "$values"
done

for chart in "${CHARTS[@]}"; do
  chart_dir="$src/examples/chart/$chart"
  if [ ! -d "$chart_dir" ]; then
    echo "chart directory not found: $chart_dir" >&2
    exit 1
  fi
  helm package "$chart_dir" \
    --version "$version" \
    --app-version "$version" \
    --destination "$output_dir"
done

ls -l "$output_dir"
