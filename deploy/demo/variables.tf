variable "github_owner" {
  description = "GitHub organization that owns the application repository."
  type        = string
  default     = "KUT-Group12"
}

variable "github_repository" {
  description = "Application repository name."
  type        = string
  default     = "kojan-map"
}

variable "render_owner_id" {
  description = "Render user or team ID (usr-... or tea-...)."
  type        = string
}

variable "tidb_host" {
  description = "Public hostname of the TiDB application database."
  type        = string
}

variable "tidb_port" {
  description = "TLS port of the TiDB application database."
  type        = number
  default     = 4000
}

variable "tidb_user" {
  description = "Least-privilege application user for the kojanmap database."
  type        = string
}

variable "tidb_password" {
  description = "Password for the TiDB application user."
  type        = string
  sensitive   = true
}

variable "google_client_id" {
  description = "Google OAuth web client ID used by the frontend and API."
  type        = string
}

variable "api_origin_key" {
  description = "Shared secret required by the Pages Function to call the API."
  type        = string
  sensitive   = true
}

variable "public_url" {
  description = "Public Cloudflare Pages origin."
  type        = string
  default     = "https://kojan-map.pages.dev"
}

variable "hosting_quota_exhausted" {
  description = "Set to render or tidb only while the corresponding free tier is exhausted."
  type        = string
  default     = ""

  validation {
    condition     = contains(["", "render", "tidb"], var.hosting_quota_exhausted)
    error_message = "hosting_quota_exhausted must be empty, render, or tidb."
  }
}

variable "cloudflare_account_id" {
  description = "Cloudflare account containing the Pages project."
  type        = string
}
