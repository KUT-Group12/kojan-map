#!/usr/bin/env bash
set -euo pipefail

: "${CLOUDFLARE_ACCOUNT_ID:?CLOUDFLARE_ACCOUNT_ID is missing}"
: "${CLOUDFLARE_API_TOKEN:?CLOUDFLARE_API_TOKEN is missing}"
: "${RENDER_API_ORIGIN:?RENDER_API_ORIGIN is missing}"
: "${API_ORIGIN_KEY:?API_ORIGIN_KEY is missing}"
: "${VITE_GOOGLE_CLIENT_ID:?VITE_GOOGLE_CLIENT_ID is missing}"
: "${GITHUB_SHA:?GITHUB_SHA is missing}"

project_name=kojan-map
api_base="https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/pages/projects/$project_name"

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

  if [[ "$HTTP_STATUS" == 404 ]]; then
    return 0
  fi
  if [[ ! "$HTTP_STATUS" =~ ^2[0-9][0-9]$ ]] || ! jq -e '.success == true' <<< "$body" >/dev/null; then
    echo "Cloudflare Pages API request failed (HTTP $HTTP_STATUS)" >&2
    jq -r '.errors[]? | "Cloudflare error \(.code): \(.message)"' <<< "$body" >&2
    return 1
  fi
}

if ! cloudflare_request GET "$api_base"; then
  exit 1
fi

if [[ "$HTTP_STATUS" == 404 ]]; then
  create_payload=$(jq -n --arg name "$project_name" \
    '{name: $name, production_branch: "main"}')
  cloudflare_request POST "$api_base" "$create_payload"
  echo "Created Cloudflare Pages project: $project_name"
fi

deployment_config=$(jq -n \
  --arg api_origin "$RENDER_API_ORIGIN" \
  --arg origin_key "$API_ORIGIN_KEY" \
  --arg google_client_id "$VITE_GOOGLE_CLIENT_ID" \
  --arg quota "${HOSTING_QUOTA_EXHAUSTED:-}" \
  'def config:
    {
        env_vars: {
          API_ORIGIN: {type: "plain_text", value: $api_origin},
          API_ORIGIN_KEY: {type: "secret_text", value: $origin_key},
          VITE_GOOGLE_CLIENT_ID: {type: "plain_text", value: $google_client_id},
          QUOTA_EXHAUSTED: (if $quota == "" then null else {type: "plain_text", value: $quota} end)
        }
    };
  {
    deployment_configs: {
      production: config,
      preview: config
    }
  }')
cloudflare_request PATCH "$api_base" "$deployment_config"

cd "$(dirname "${BASH_SOURCE[0]}")/../frontend"
npx --yes wrangler@4.172.1 pages deploy build \
  --project-name="$project_name" --branch=main --commit-hash="$GITHUB_SHA"
