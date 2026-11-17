resource "aws_sns_topic" "orders" {
  name = "lab-order-placed"
}

resource "aws_sqs_queue" "orders_dlq" {
  name                      = "lab-orders-dlq"
  message_retention_seconds = 1209600 # 14 days, the maximum
}

resource "aws_sqs_queue" "orders" {
  name                       = "lab-orders"
  visibility_timeout_seconds = 60 # ≥ 6 × Lambda timeout (10 s)
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.orders_dlq.arn
    maxReceiveCount     = 2 # 2 attempts, then DLQ
  })
}

# Mechanism 2: SNS (the caller) may send to this queue, only from our topic
resource "aws_sqs_queue_policy" "orders" {
  queue_url = aws_sqs_queue.orders.id # for SQS, .id is the queue URL
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "sns.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.orders.arn
      Condition = { ArnEquals = { "aws:SourceArn" = aws_sns_topic.orders.arn } }
    }]
  })
}

resource "aws_sns_topic_subscription" "orders" {
  topic_arn            = aws_sns_topic.orders.arn
  protocol             = "sqs"
  endpoint             = aws_sqs_queue.orders.arn
  raw_message_delivery = true # deliver only the message, without SNS's JSON wrapper
}
