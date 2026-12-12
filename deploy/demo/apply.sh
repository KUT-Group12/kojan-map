#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
terraform_dir="$repo_root/deploy/demo"

if [[ -f "$repo_root/.envrc" ]]; then
  set -a
  # .envrc is the project's ignored local credential file.
  source "$repo_root/.envrc"
  set +a
fi

cloudflare_token_has_pages_access() {
  [[ -n "${CLOUDFLARE_API_TOKEN:-}" &&
    -n "${CLOUDFLARE_ACCOUNT_ID:-}" ]] || return 1

  python3 - <<'PY'
import json
import os
import urllib.error
import urllib.request

headers = {"Authorization": f"Bearer {os.environ['CLOUDFLARE_API_TOKEN']}"}
url = (
    "https://api.cloudflare.com/client/v4/accounts/"
    f"{os.environ['CLOUDFLARE_ACCOUNT_ID']}/pages/projects"
)
request = urllib.request.Request(url, headers=headers)
try:
    with urllib.request.urlopen(request, timeout=20) as response:
        data = json.load(response)
except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
    raise SystemExit(1)
if not data.get("success"):
    raise SystemExit(1)
PY
}

if ! cloudflare_token_has_pages_access && [[ -t 0 ]]; then
  cat >&2 <<'EOF'
Cloudflare token setup:
  Open https://dash.cloudflare.com/?to=/:account/api-tokens
  Create Token > Create Custom Token
  Add Account permission "Cloudflare Pages: Edit" for the account containing
  the kojan-map Pages project, then create and copy the token.
EOF
  read -r -s -p "Enter an active Cloudflare Pages Edit token: " CLOUDFLARE_API_TOKEN
  printf '\n'
  export CLOUDFLARE_API_TOKEN
fi

cloudflare_access_ok=0
if cloudflare_token_has_pages_access; then
  cloudflare_access_ok=1
else
  echo "CLOUDFLARE_API_TOKEN is invalid or lacks Pages read access." >&2
fi

if [[ -z "${GOOGLE_CLIENT_ID:-}" &&
      "$cloudflare_access_ok" == 1 ]]; then
  GOOGLE_CLIENT_ID=$(python3 - <<'PY'
import json
import os
import urllib.error
import urllib.request

url = (
    "https://api.cloudflare.com/client/v4/accounts/"
    f"{os.environ['CLOUDFLARE_ACCOUNT_ID']}/pages/projects/kojan-map"
)
request = urllib.request.Request(
    url,
    headers={"Authorization": f"Bearer {os.environ['CLOUDFLARE_API_TOKEN']}"},
)
try:
    with urllib.request.urlopen(request, timeout=20) as response:
        project = json.load(response)["result"]
except (urllib.error.URLError, TimeoutError, KeyError, json.JSONDecodeError):
    raise SystemExit(0)

value = (
    project.get("deployment_configs", {})
    .get("production", {})
    .get("env_vars", {})
    .get("VITE_GOOGLE_CLIENT_ID", {})
    .get("value", "")
)
if value:
    print(value)
PY
)
  export GOOGLE_CLIENT_ID
fi

if [[ -z "${GOOGLE_CLIENT_ID:-}" && -t 0 ]]; then
  cat >&2 <<'EOF'
Google OAuth client setup:
  Open https://console.cloud.google.com/auth/clients
  Create client > Web application.
  Add https://kojan-map.pages.dev under Authorized JavaScript origins.
  Copy the Client ID (not a client secret). If Google asks for branding first,
  use https://kojan-map.pages.dev/about.html and
  https://kojan-map.pages.dev/privacy.html as the home and privacy URLs.
EOF
  read -r -p "Enter the Google OAuth Web client ID: " GOOGLE_CLIENT_ID
  export GOOGLE_CLIENT_ID
fi

if [[ -z "${RENDER_API_KEY:-}" && -t 0 ]]; then
  cat >&2 <<'EOF'
Render API key setup:
  Open https://dashboard.render.com/u/settings?add-api-key
  Create an API key for the workspace where kojan-map-api will run.
  Grant Services: Read & write, Environment variables and secret files:
  Read & write, and Deploys: Run. Under Workspaces, grant Read for the
  permission that includes log and metric streams. Terraform reads the
  service's log stream settings. Then generate and copy the key.
EOF
  read -r -s -p "Enter a Render API key: " RENDER_API_KEY
  printf '\n'
  export RENDER_API_KEY
fi

if [[ -z "${RENDER_OWNER_ID:-}" && -n "${RENDER_API_KEY:-}" ]]; then
  RENDER_OWNER_ID=$(python3 - <<'PY'
import json
import os
import urllib.error
import urllib.request

request = urllib.request.Request(
    "https://api.render.com/v1/owners?limit=100",
    headers={"Authorization": f"Bearer {os.environ['RENDER_API_KEY']}"},
)
try:
    with urllib.request.urlopen(request, timeout=20) as response:
        owners = json.load(response)
except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
    raise SystemExit(0)

owner_ids = {item["owner"]["id"] for item in owners if item.get("owner", {}).get("id")}
if len(owner_ids) == 1:
    print(owner_ids.pop())
PY
)
  export RENDER_OWNER_ID
fi

if [[ -z "${RENDER_OWNER_ID:-}" && -t 0 ]]; then
  echo "Find the workspace ID in its Render dashboard URL or workspace settings." >&2
  read -r -p "Enter the Render workspace ID (usr-... or tea-...): " RENDER_OWNER_ID
  export RENDER_OWNER_ID
fi

required_vars=(
  API_ORIGIN_KEY
  CLOUDFLARE_ACCOUNT_ID
  CLOUDFLARE_API_TOKEN
  GOOGLE_CLIENT_ID
  KOJAN_TIDB_DB_HOST
  KOJAN_TIDB_DB_PASSWORD
  KOJAN_TIDB_DB_PORT
  KOJAN_TIDB_DB_USER
  RENDER_API_KEY
)
if [[ -n "${RENDER_API_KEY:-}" && -z "${RENDER_OWNER_ID:-}" ]]; then
  required_vars+=(RENDER_OWNER_ID)
fi

missing=()
for name in "${required_vars[@]}"; do
  if [[ -z "${!name:-}" ]]; then
    missing+=("$name")
  fi
done

if ((${#missing[@]} > 0)); then
  printf 'Missing local configuration: %s\n' "${missing[*]}" >&2
  printf 'Enter these values interactively or add them to .envrc; do not commit or paste secrets into chat.\n' >&2
  if ((cloudflare_access_ok == 0)); then
    echo "Replace CLOUDFLARE_API_TOKEN with an active token that can edit Pages." >&2
  fi
  exit 1
fi

if ((cloudflare_access_ok == 0)); then
  echo "Replace CLOUDFLARE_API_TOKEN with an active token that can edit Pages." >&2
  exit 1
fi

if ! [[ "$KOJAN_TIDB_DB_PORT" =~ ^[0-9]+$ ]]; then
  echo "KOJAN_TIDB_DB_PORT must be numeric" >&2
  exit 1
fi

export GITHUB_TOKEN
GITHUB_TOKEN=$(gh auth token)
if [[ -z "$GITHUB_TOKEN" ]]; then
  echo "Authenticate gh with repository administration permissions first." >&2
  exit 1
fi

export TF_VAR_render_owner_id="$RENDER_OWNER_ID"
export TF_VAR_tidb_host="$KOJAN_TIDB_DB_HOST"
export TF_VAR_tidb_port="$KOJAN_TIDB_DB_PORT"
export TF_VAR_tidb_user="$KOJAN_TIDB_DB_USER"
export TF_VAR_tidb_password="$KOJAN_TIDB_DB_PASSWORD"
export TF_VAR_google_client_id="$GOOGLE_CLIENT_ID"
export TF_VAR_api_origin_key="$API_ORIGIN_KEY"
export TF_VAR_cloudflare_account_id="$CLOUDFLARE_ACCOUNT_ID"

umask 077
terraform -chdir="$terraform_dir" init
terraform -chdir="$terraform_dir" validate
terraform -chdir="$terraform_dir" apply

printf '%s' "$CLOUDFLARE_API_TOKEN" |
  gh secret set CLOUDFLARE_API_TOKEN --env demo --repo KUT-Group12/kojan-map
printf '%s' "$RENDER_API_KEY" |
  gh secret set RENDER_API_KEY --env demo --repo KUT-Group12/kojan-map
printf '%s' "$API_ORIGIN_KEY" |
  gh secret set API_ORIGIN_KEY --env demo --repo KUT-Group12/kojan-map

previous_run=$(gh run list \
  --workflow deploy.yml --branch main --event workflow_dispatch --limit 1 \
  --json databaseId --jq '.[0].databaseId // ""' \
  --repo KUT-Group12/kojan-map)
gh workflow run deploy.yml --ref main --repo KUT-Group12/kojan-map

deployment_run=""
for _ in {1..20}; do
  current_run=$(gh run list \
    --workflow deploy.yml --branch main --event workflow_dispatch --limit 1 \
    --json databaseId --jq '.[0].databaseId // ""' \
    --repo KUT-Group12/kojan-map)
  if [[ -n "$current_run" && "$current_run" != "$previous_run" ]]; then
    deployment_run=$current_run
    break
  fi
  sleep 3
done

if [[ -z "$deployment_run" ]]; then
  echo "The production workflow was dispatched but its run ID could not be found." >&2
  exit 1
fi

gh run watch "$deployment_run" --exit-status --repo KUT-Group12/kojan-map
