terraform {
  required_version = ">= 1.8"
  required_providers {
    tidbcloud = {
      source  = "tidbcloud/tidbcloud"
      version = "0.4.11"
    }
  }
}

resource "tidbcloud_serverless_cluster" "demo" {
  display_name = "kojan-map-demo"
  region = {
    name = "regions/aws-ap-southeast-1"
  }
  spending_limit = {
    monthly = 0
  }

  lifecycle {
    prevent_destroy = true
  }
}

output "db_host" {
  value = tidbcloud_serverless_cluster.demo.endpoints.public.host
}

output "db_port" {
  value = tidbcloud_serverless_cluster.demo.endpoints.public.port
}

output "db_user_prefix" {
  value = tidbcloud_serverless_cluster.demo.user_prefix
}
