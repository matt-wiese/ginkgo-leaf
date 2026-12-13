output "bucket_name" {
  value = module.site.bucket_name
}

output "distribution_id" {
  value = module.site.distribution_id
}

output "distribution_domain_name" {
  value = module.site.distribution_domain_name
}

output "certificate_arn" {
  value = module.site.certificate_arn
}

output "url" {
  value = module.site.url
}

output "deploy_role_arn" {
  value = module.deploy_role.role_arn
}

output "distribution_arn" {
  value = module.site.distribution_arn
}

output "fonts_bucket_name" {
  value = module.site.fonts_bucket_name
}

output "basic_auth_kvs_arn" {
  value = module.site.basic_auth_kvs_arn
}
