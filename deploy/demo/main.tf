resource "render_web_service" "api" {
  name              = "kojan-map-api"
  plan              = "free"
  region            = "singapore"
  health_check_path = "/health"

  runtime_source = {
    docker = {
      repo_url            = "https://github.com/${var.github_owner}/${var.github_repository}"
      branch              = "main"
      auto_deploy         = false
      auto_deploy_trigger = "off"
      context             = "./backend"
      dockerfile_path     = "./backend/Dockerfile.render"
    }
  }

  env_vars = {
    APP_ENV          = { value = "production" }
    GIN_MODE         = { value = "release" }
    DB_TLS           = { value = "true" }
    DB_NAME          = { value = "kojanmap" }
    DB_HOST          = { value = var.tidb_host }
    DB_PORT          = { value = tostring(var.tidb_port) }
    DB_USER          = { value = var.tidb_user }
    DB_PASSWORD      = { value = var.tidb_password }
    JWT_SECRET_KEY   = { generate_value = true }
    GOOGLE_CLIENT_ID = { value = var.google_client_id }
    FRONTEND_URL     = { value = var.public_url }
    ALLOWED_ORIGINS  = { value = var.public_url }
    API_ORIGIN_KEY   = { value = var.api_origin_key }
  }

  lifecycle {
    # Preserve the existing signing key when importing a service.
    ignore_changes = [env_vars["JWT_SECRET_KEY"]]
  }
}

resource "github_repository_environment" "demo" {
  repository  = var.github_repository
  environment = "demo"

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "main" {
  repository     = var.github_repository
  environment    = github_repository_environment.demo.environment
  branch_pattern = "main"
}

locals {
  github_environment_variables = merge({
    CLOUDFLARE_ACCOUNT_ID = var.cloudflare_account_id
    GOOGLE_CLIENT_ID      = var.google_client_id
    PUBLIC_URL            = var.public_url
    RENDER_API_ORIGIN     = render_web_service.api.url
    RENDER_SERVICE_ID     = render_web_service.api.id
    },
    var.hosting_quota_exhausted == "" ? {} : {
      HOSTING_QUOTA_EXHAUSTED = var.hosting_quota_exhausted
    }
  )
}

resource "github_actions_environment_variable" "demo" {
  for_each = local.github_environment_variables

  repository    = var.github_repository
  environment   = github_repository_environment.demo.environment
  variable_name = each.key
  value         = each.value
}
