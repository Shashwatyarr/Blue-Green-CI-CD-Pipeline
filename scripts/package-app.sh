#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${1:-${APP_VERSION:-1.0.0}}"
OUT="${2:-$ROOT/application-$VERSION.zip}"

cd "$ROOT/application"
npm ci
npm test
npm run lint
rm -f "$OUT"
zip -r "$OUT" package.json package-lock.json Procfile src
echo "$OUT"
