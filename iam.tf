data "aws_caller_identity" "current" {}

# Role: no permissions on its own
resource "aws_iam_role" "auditor" {
  name = "ReadOnlyAuditor"

  # Trust policy: WHO can assume this role
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = { Project = "aws-terraform-lab" }
}

# Permissions policy: WHAT the role can do (read-only)
resource "aws_iam_role_policy_attachment" "auditor_readonly" {
  role       = aws_iam_role.auditor.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}
