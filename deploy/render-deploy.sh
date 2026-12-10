#!/usr/bin/env bash
set -euo pipefail

: "${RENDER_SERVICE_ID:?RENDER_SERVICE_ID is missing}"
: "${RENDER_API_KEY:?RENDER_API_KEY is missing}"
: "${GITHUB_SHA:?GITHUB_SHA is missing}"

service_url="https://api.render.com/v1/services/$RENDER_SERVICE_ID/deploys"
headers=(-H "Authorization: Bearer $RENDER_API_KEY" -H "Accept: application/json")

# POST は応答が途切れても自動再送しない。同じコミットの二重デプロイを防ぐ。
request=$(jq -n --arg sha "$GITHUB_SHA" '{commitId: $sha}')
deployment=$(curl --fail --silent --show-error --max-time 30 \
  "${headers[@]}" -H 'Content-Type: application/json' \
  --data "$request" "$service_url")
deployment_id=$(jq -er '.id' <<< "$deployment")
echo "Render deploy: $deployment_id"

for ((attempt = 1; attempt <= 80; attempt++)); do
  deployment=$(curl --fail --silent --show-error --max-time 30 --retry 3 \
    "${headers[@]}" "$service_url/$deployment_id")
  status=$(jq -er '.status' <<< "$deployment")

  case "$status" in
    live)
      jq -e --arg sha "$GITHUB_SHA" '.commit.id == $sha' <<< "$deployment" >/dev/null
      exit 0
      ;;
    deactivated|build_failed|update_failed|canceled|pre_deploy_failed)
      echo "Render deploy $deployment_id ended with $status"
      exit 1
      ;;
  esac

  sleep 10
done

echo "Render deploy $deployment_id did not become live before the timeout"
exit 1
