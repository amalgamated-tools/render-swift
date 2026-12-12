#!/bin/bash
# Fetch the pinned patched spec from render-openapi and regenerate the Swift client.
#
# The spec patches live in amalgamated-tools/render-openapi, shared with the other SDKs. This repo
# pins one of its releases in render-openapi.version. Both the spec and the generated Swift are
# committed, so an update turns into two reviewable diffs rather than a surprise build break.
#
# Usage: Scripts/generate-api.sh [release-tag]   (defaults to the pinned tag)
set -euo pipefail

PKG="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SPEC="$PKG/openapi.json"
CONFIG="$PKG/openapi-generator-config.yaml"
OUT="$PKG/Sources/RenderAPI/Generated"
TAG="${1:-$(tr -d '[:space:]' < "$PKG/render-openapi.version")}"

echo "==> Downloading render-openapi $TAG"
curl -sSfL -o "$SPEC" \
  "https://github.com/amalgamated-tools/render-openapi/releases/download/$TAG/openapi.json"
echo "$TAG" > "$PKG/render-openapi.version"

echo "==> Generating Swift client"
# Invoked as a plain executable rather than as a build-tool plugin, so that the generated
# sources can be committed and the spec kept outside Sources/. Also avoids Xcode's
# per-checkout "Trust & Enable" plugin prompt.
cd "$PKG"
rm -rf "$OUT"
mkdir -p "$OUT"
swift run -q swift-openapi-generator generate "$SPEC" \
  --config "$CONFIG" \
  --output-directory "$OUT"

# The generator always emits all three files; Server.swift is empty because we only request
# types+client. Drop it rather than committing a stub.
rm -f "$OUT/Server.swift"

echo "==> Generated:"
wc -l "$OUT"/*.swift

echo "==> Done. Review with: git diff --stat -- \"$PKG\""
