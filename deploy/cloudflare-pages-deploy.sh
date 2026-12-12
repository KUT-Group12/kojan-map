#!/usr/bin/env bash
set -euo pipefail

: "${CLOUDFLARE_ACCOUNT_ID:?CLOUDFLARE_ACCOUNT_ID is missing}"
: "${CLOUDFLARE_API_TOKEN:?CLOUDFLARE_API_TOKEN is missing}"
: "${RENDER_API_ORIGIN:?RENDER_API_ORIGIN is missing}"
: "${API_ORIGIN_KEY:?API_ORIGIN_KEY is missing}"
: "${VITE_GOOGLE_CLIENT_ID:?VITE_GOOGLE_CLIENT_ID is missing}"
: "${GITHUB_SHA:?GITHUB_SHA is missing}"

project_name=kojan-map
projects_url="https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/pages/projects"
project_url="$projects_url/$project_name"

if ! python3 - "$RENDER_API_ORIGIN" <<'PY'
import sys
from urllib.parse import urlsplit

url = urlsplit(sys.argv[1])
if url.scheme != "https" or not url.netloc or url.username or url.password:
    raise SystemExit("RENDER_API_ORIGIN must be an HTTPS URL without credentials")
PY
then
  exit 1
fi

cloudflare_request() {
  local method=$1 url=$2 payload=${3-} response body

  if [[ -n "$payload" ]]; then
    response=$(printf '%s' "$payload" | curl --silent --show-error --max-time 30 \
      --request "$method" \
      --header "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
      --header 'Content-Type: application/json' \
      --data-binary @- \
      --write-out $'\n%{http_code}' "$url")
  else
    response=$(curl --silent --show-error --max-time 30 \
      --request "$method" \
      --header "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
      --header 'Content-Type: application/json' \
      --write-out $'\n%{http_code}' "$url")
  fi

  HTTP_STATUS=${response##*$'\n'}
  body=${response%$'\n'*}
  API_RESPONSE=$body

  if [[ "$method" == GET && "$HTTP_STATUS" == 404 ]]; then
    return 0
  fi
  if [[ ! "$HTTP_STATUS" =~ ^2[0-9][0-9]$ ]] || ! jq -e '.success == true' <<< "$body" >/dev/null; then
    echo "Cloudflare Pages API request failed (HTTP $HTTP_STATUS)" >&2
    jq -r '.errors[]? | "Cloudflare error \(.code): \(.message)"' <<< "$body" >&2
    return 1
  fi
}

if ! cloudflare_request GET "$project_url"; then
  exit 1
fi

if [[ "$HTTP_STATUS" == 404 ]]; then
  create_payload=$(jq -n --arg name "$project_name" \
    '{name: $name, production_branch: "main"}')
  cloudflare_request POST "$projects_url" "$create_payload"
  echo "Created Cloudflare Pages project: $project_name"
fi

if ! jq -e --arg domain "$project_name.pages.dev" \
  '.result.subdomain == $domain and .result.production_branch == "main"' \
  <<< "$API_RESPONSE" >/dev/null; then
  echo "Cloudflare Pages project must use $project_name.pages.dev and production branch main" >&2
  exit 1
fi

runtime_vars=$(jq -n \
  --arg api_origin "$RENDER_API_ORIGIN" \
  --arg google_client_id "$VITE_GOOGLE_CLIENT_ID" \
  --arg quota "${HOSTING_QUOTA_EXHAUSTED:-}" \
  '{API_ORIGIN: $api_origin, VITE_GOOGLE_CLIENT_ID: $google_client_id}
   + (if $quota == "" then {} else {QUOTA_EXHAUSTED: $quota} end)')

deployment_config=$(jq --argjson vars "$runtime_vars" \
  'def config:
    {
      env_vars: ({QUOTA_EXHAUSTED: null}
        + ($vars | map_values({type: "plain_text", value: .}))
        + {API_ORIGIN_KEY: {type: "secret_text", value: env.API_ORIGIN_KEY}})
    };
  {
    deployment_configs: {
      production: config,
      preview: config
    }
  }
  # Only the tested GitHub Actions run should publish the production branch.
  + (if .result.source.config.production_deployments_enabled == true
     then {source: (.result.source | .config.production_deployments_enabled = false)}
     else {} end)' <<< "$API_RESPONSE")
cloudflare_request PATCH "$project_url" "$deployment_config"

frontend_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../frontend" && pwd)
deployment_dir=$(mktemp -d)
trap 'rm -rf "$deployment_dir"' EXIT
ln -s "$frontend_dir/build" "$deployment_dir/build"
ln -s "$frontend_dir/functions" "$deployment_dir/functions"

# Pages deploy applies the Wrangler config to production. Include the plain
# runtime bindings there, and keep the shared secret in the Pages API only.
jq --argjson vars "$runtime_vars" '.vars = ((.vars // {}) + $vars)' \
  "$frontend_dir/wrangler.json" > "$deployment_dir/wrangler.json"
npx --yes wrangler@4.172.1 --cwd "$deployment_dir" pages deploy build \
  --project-name="$project_name" --branch=main --commit-hash="$GITHUB_SHA" --commit-dirty=false
