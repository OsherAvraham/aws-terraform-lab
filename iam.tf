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

# Role that EC2 instances can assume
resource "aws_iam_role" "ec2_ssm" {
  name = "lab-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = { Project = "aws-terraform-lab" }
}

# Permissions policy: lets Session Manager manage the instance
resource "aws_iam_role_policy_attachment" "ec2_ssm_core" {
  role       = aws_iam_role.ec2_ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Instance profile: wraps the role so an EC2 instance can use it
resource "aws_iam_instance_profile" "ec2_ssm" {
  name = "lab-ec2-ssm-profile"
  role = aws_iam_role.ec2_ssm.name
}
