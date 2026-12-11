output "render_api_origin" {
  description = "Render API origin configured in GitHub and Cloudflare Pages."
  value       = render_web_service.api.url
}

output "render_service_id" {
  description = "Render service ID used by the deployment workflow."
  value       = render_web_service.api.id
}
