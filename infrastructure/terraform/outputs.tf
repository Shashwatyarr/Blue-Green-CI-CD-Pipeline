output "application_name" {
  value = aws_elastic_beanstalk_application.app.name
}
output "blue_environment_name" {
  value = module.blue.environment_name
}
output "green_environment_name" {
  value = module.green.environment_name
}
output "blue_url" {
  value = "http://${module.blue.cname}"
}
output "green_url" {
  value = "http://${module.green.cname}"
}
output "artifact_bucket" {
  value = aws_s3_bucket.artifacts.id
}
