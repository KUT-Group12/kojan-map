terraform {
  required_version = ">= 1.8"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
    render = {
      source  = "render-oss/render"
      version = "~> 1.0"
    }
  }
}

provider "github" {
  owner = var.github_owner
}

provider "render" {
  owner_id                         = var.render_owner_id
  skip_deploy_after_service_update = true
}
