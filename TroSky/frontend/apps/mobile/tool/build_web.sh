#!/usr/bin/env bash
# Builds the passenger app for the web (WEB.md) into apps/mobile/build/web.
#
# Usage (from anywhere):
#   apps/mobile/tool/build_web.sh [--env staging|prod]   # default: staging
#
# On a machine without Flutter (Render's static-site builder), it first
# fetches the Flutter release CI uses (FLUTTER_VERSION in
# .github/workflows/frontend.yml) into ~/flutter, once per build cache.
#
# Settings come from the committed template env/<env>.example.json (public
# values only) through tool/web_env.dart, which turns the tester menu off and
# takes API_BASE_URL, SENTRY_DSN and HELP_CENTRE_URL from the environment if
# they are set there. Nothing secret is read or printed.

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
  if [ ! -x "$HOME/flutter/bin/flutter" ]; then
    echo "Fetching Flutter $FLUTTER_VERSION"
    git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" \
      https://github.com/flutter/flutter.git "$HOME/flutter"
  fi
  export PATH="$HOME/flutter/bin:$PATH"
fi
flutter --disable-analytics >/dev/null 2>&1 || true
flutter --version | head -n 1

cd "$app_dir"
flutter pub get
settings="$(mktemp --suffix=.json 2>/dev/null || mktemp)"
trap 'rm -f "$settings"' EXIT
dart run tool/web_env.dart "$frontend_dir/env/$ENV_NAME.example.json" "$settings"
flutter build web --release --dart-define-from-file="$settings"
echo "Built $app_dir/build/web"
