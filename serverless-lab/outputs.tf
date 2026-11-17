output "topic_arn" { value = aws_sns_topic.orders.arn }
output "queue_url" { value = aws_sqs_queue.orders.id }
output "dlq_url" { value = aws_sqs_queue.orders_dlq.id }
