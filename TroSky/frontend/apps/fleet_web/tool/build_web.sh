#!/usr/bin/env bash
# Builds the fleet owner console into apps/fleet_web/build/web, with the same
# protections as the passenger web app (apps/mobile/tool/build_web.sh): the
# tester menu off, settings a browser can't use refused, and a
# Content-Security-Policy that names only the hosts the console talks to, so
# an injected script can't load code or send a fleet owner's session
# anywhere else. Only this script's output is ever deployed.
#
# Usage (from anywhere):
#   apps/fleet_web/tool/build_web.sh [--env staging|prod]   # default: staging
#
# Settings and the policy come from the passenger app's tool/web_env.dart
# (one place to keep them right). On a machine without Flutter (Render's
# static-site builder) it fetches the Flutter release CI uses.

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
web_env="$frontend_dir/apps/mobile/tool/web_env.dart"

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
dart run "$web_env" settings \
  "$frontend_dir/env/$ENV_NAME.example.json" "$settings"
flutter build web --release --no-web-resources-cdn --csp \
  --dart-define-from-file="$settings"
dart run "$web_env" policy "$settings" build/web/index.html
echo "Built $app_dir/build/web"
