# Latest Amazon Linux 2023 AMI ID, published by AWS in SSM Parameter Store
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# App server in the PRIVATE subnet, hardened baseline
resource "aws_instance" "app" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.private.id
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2_ssm.name
  associate_public_ip_address = false

  # IMDSv2 only, and not reachable from containers
  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  # Encrypted root disk
  root_block_device {
    encrypted   = true
    volume_type = "gp3"
  }

  tags = { Name = "lab-app-server" }
}
