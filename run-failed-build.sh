#!/usr/bin/env bash
set -euo pipefail
set +x

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APK="$ROOT/apk/trvis-uitest.apk"
PROJECT="trvis-kritansh"
BUILD_NAME="${BUILD_NAME:-trvis-kritansh nightly}"
DEVICE="${BS_DEVICE:-Samsung Galaxy Tab A9 Plus}"
OS_VERSION="${BS_OS_VERSION:-14.0}"
HUB="https://hub-cloud.browserstack.com/wd/hub"
API="https://api-cloud.browserstack.com/app-automate"
RENDER_URL="https://trvis-kritansh-server.onrender.com/"
DRY_RUN=0

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    *) echo "unknown argument: $arg" >&2; exit 2 ;;
  esac
done

missing=()
[ -n "${BROWSERSTACK_USERNAME:-}" ] || missing+=(BROWSERSTACK_USERNAME)
[ -n "${BROWSERSTACK_ACCESS_KEY:-}" ] || missing+=(BROWSERSTACK_ACCESS_KEY)
if [ ${#missing[@]} -gt 0 ]; then
  echo "missing environment: ${missing[*]}" >&2
  exit 1
fi
if [ -z "${BROWSERSTACK_APP:-}" ] && [ ! -f "$APK" ]; then
  echo "no APK at $APK and BROWSERSTACK_APP is not set" >&2
  exit 1
fi

bs_curl() {
  printf 'user = "%s:%s"\n' "$BROWSERSTACK_USERNAME" "$BROWSERSTACK_ACCESS_KEY" | curl -sS -K - "$@"
}

json_field() {
  python3 -I -c 'import json,sys; d=json.load(sys.stdin); print(d.get(sys.argv[1]) or "")' "$1"
}

find_build_url() {
  bs_curl "$API/builds.json?limit=20" | python3 -I -c '
import json, sys
name = sys.argv[1]
for item in json.load(sys.stdin):
    b = item.get("automation_build", item)
    if b.get("name") == name and b.get("status") == "running" or b.get("name") == name and sys.argv[2] == "any":
        print("https://app-automate.browserstack.com/dashboard/v2/builds/" + b["hashed_id"])
        break
' "$BUILD_NAME" "${1:-running}"
}

if [ "${USE_RENDER_SERVER:-0}" = 1 ]; then
  export TRVIS_REFERENCE_SERVER="$RENDER_URL"
fi

echo "user:      BROWSERSTACK_USERNAME is set (${#BROWSERSTACK_USERNAME} chars)"
echo "key:       BROWSERSTACK_ACCESS_KEY is set (${#BROWSERSTACK_ACCESS_KEY} chars)"
echo "project:   $PROJECT"
echo "build:     $BUILD_NAME"
echo "device:    $DEVICE / Android $OS_VERSION"
echo "app:       ${BROWSERSTACK_APP:-upload $APK with custom_id=$PROJECT}"
echo "reference: ${TRVIS_REFERENCE_SERVER:-default (http://localhost:8080/, env fault kept)}"

if [ "$DRY_RUN" = 1 ]; then
  echo "dry run: environment parsed, nothing uploaded or run"
  exit 0
fi

if [ -z "${BROWSERSTACK_APP:-}" ]; then
  echo "uploading $APK ..."
  upload="$(bs_curl -X POST "$API/upload" -F "file=@$APK" --form-string "custom_id=$PROJECT")"
  BROWSERSTACK_APP="$(printf '%s' "$upload" | json_field app_url)"
  if [ -z "$BROWSERSTACK_APP" ]; then
    echo "upload failed: $(printf '%s' "$upload" | json_field error)" >&2
    exit 1
  fi
  echo "app:       $BROWSERSTACK_APP"
fi

cd "$ROOT/TRViS.UITests"
export MSBuildEnableWorkloadResolver=false
export BROWSERSTACK_APP BROWSERSTACK_BUILD_NAME="$BUILD_NAME" BS_BUILD_NAME="$BUILD_NAME"
export BS_PROJECT_NAME="$PROJECT" BS_DEVICE="$DEVICE" BS_OS_VERSION="$OS_VERSION" UITEST_PLATFORM=android

dotnet build -v q

dotnet test --no-build --logger "trx;LogFileName=full.trx" --results-directory ./TestResults -- \
  'TestRunParameters.Parameter(name="platform", value="android")' \
  "TestRunParameters.Parameter(name=\"appPath\", value=\"$BROWSERSTACK_APP\")" \
  "TestRunParameters.Parameter(name=\"appiumUrl\", value=\"$HUB\")" &
test_pid=$!

build_url=""
for _ in $(seq 1 60); do
  kill -0 "$test_pid" 2>/dev/null || break
  build_url="$(find_build_url running || true)"
  [ -n "$build_url" ] && { echo "build URL: $build_url"; break; }
  sleep 10
done

set +e
wait "$test_pid"
status=$?
set -e

[ -n "$build_url" ] || build_url="$(find_build_url any || true)"
echo "dotnet test exit code: $status (failures are expected on seeded-nightly)"
echo "results:   $ROOT/TRViS.UITests/TestResults/full.trx"
echo "build URL: ${build_url:-not found; open https://app-automate.browserstack.com/dashboard/v2 and pick project $PROJECT}"
