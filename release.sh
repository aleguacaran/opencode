#!/bin/sh
# Build the latest opencode release and deploy it to the base3 server.
# Produces:
#   - opencode-headless:latest (node-based, runs on any x86-64 — this is what ships to base3)
#   - releases/opencode-node-linux-x64.tar.gz (portable node tarball)
# Run again whenever a new version is released (or pass one: ./release.sh 2.4.6).
set -e

SRC_DIR=$(cd "$(dirname "$0")" && pwd)
PROJECT_DIR=$(dirname "$SRC_DIR")
SERVER=base3
HEADLESS=opencode-headless:latest

# 1. Latest version from the npm registry (same source the release tooling uses)
VERSION=${1:-$(curl -fsSL "https://registry.npmjs.org/@opencode%2Fcli/latest" | sed -n 's/.*"version":"\([^"]*\)".*/\1/p' | head -1)}
echo "==> building opencode $VERSION"

# 2. Full build in one container run: workspace install + node bundle + staging
docker compose -f "$SRC_DIR/compose.yml" run --rm -e OPENCODE_VERSION="$VERSION" builder

# 3. Build and ship the headless (node-based) image to the server
docker compose -f "$SRC_DIR/compose.yml" build headless
docker save "$HEADLESS" | gzip | ssh -o BatchMode=yes "$SERVER" "docker load"

# 4. Smoke test on the server
ssh -o BatchMode=yes "$SERVER" "docker run --rm $HEADLESS run 'say hi in five words'"
echo "==> deployed $HEADLESS (opencode $VERSION) to $SERVER"