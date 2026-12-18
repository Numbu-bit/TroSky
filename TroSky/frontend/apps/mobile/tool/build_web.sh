#!/usr/bin/env bash
# Builds the passenger app for the web (WEB.md) into apps/mobile/build/web.
# Only this script's output is ever deployed: a hand-made build can carry the
# tester menu (env/staging.json) and has no Content-Security-Policy.
#
# Usage (from anywhere):
#   apps/mobile/tool/build_web.sh [--env staging|prod]   # default: staging
#
# On a machine without Flutter (Render's static-site builder), it first
# fetches the Flutter release CI uses into ~/flutter-<version>. FLUTTER_VERSION
# below must match .github/workflows/frontend.yml (test/tool/web_env_test.dart
# fails when they differ), and the build stops if another version is found.
#
# Settings come from the committed template env/<env>.example.json (public
# values only) through tool/web_env.dart, which turns the tester menu off,
# takes API_BASE_URL with WS_BASE_URL, MAP_TILE_URL, SENTRY_DSN and
# HELP_CENTRE_URL from the environment if they are set there, and stops the
# build on settings a browser can't use. It then writes the page's
# Content-Security-Policy into build/web/index.html. Nothing secret is read
# or printed.

set -euo pipefail

FLUTTER_VERSION="3.44.2"
ENV_NAME="staging"
while (($# > 0)); do
  case "$1" in
    --env) ENV_NAME="${2:?--env needs a value}"; shift 2 ;;
    --env=*) ENV_NAME="${1#--env=}"; shift ;;
    *) echo "unknown argument: $1" >&2; exit 64 ;;
  esac
done
case "$ENV_NAME" in
  staging | prod) ;;
  *) echo "--env must be staging or prod" >&2; exit 64 ;;
esac

app_dir="$(cd "$(dirname "$0")/.." && pwd)"
frontend_dir="$(cd "$app_dir/../.." && pwd)"

if ! command -v flutter >/dev/null 2>&1; then
  flutter_dir="$HOME/flutter-$FLUTTER_VERSION"
  if [ ! -x "$flutter_dir/bin/flutter" ]; then
    echo "Fetching Flutter $FLUTTER_VERSION"
    rm -rf "$flutter_dir"
    git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" \
      https://github.com/flutter/flutter.git "$flutter_dir"
  fi
  export PATH="$flutter_dir/bin:$PATH"
fi
flutter --disable-analytics >/dev/null 2>&1 || true
version="$(flutter --version 2>/dev/null)"
case "$version" in
  "Flutter $FLUTTER_VERSION "*) echo "Flutter $FLUTTER_VERSION" ;;
  *)
    echo "Needs Flutter $FLUTTER_VERSION, found: ${version%%$'\n'*}" >&2
    exit 1
    ;;
esac

cd "$app_dir"
flutter pub get
settings="$(mktemp --suffix=.json 2>/dev/null || mktemp)"
trap 'rm -f "$settings"' EXIT
dart run tool/web_env.dart settings \
  "$frontend_dir/env/$ENV_NAME.example.json" "$settings"
# CanvasKit from the site itself, not Google's CDN, and no generated code:
# the page's policy then allows scripts from the site only.
flutter build web --release --no-web-resources-cdn --csp \
  --dart-define-from-file="$settings"
dart run tool/web_env.dart policy "$settings" build/web/index.html
echo "Built $app_dir/build/web"
