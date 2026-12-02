output "db_address" {
  value = aws_db_instance.lab.address # hostname only, without the port
}
output "db_secret_arn" {
  value = aws_db_instance.lab.master_user_secret[0].secret_arn
}
output "app_instance_id" {
  value = aws_instance.app.id
}
