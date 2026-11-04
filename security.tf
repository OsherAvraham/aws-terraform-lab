# Security Group for app servers in the private subnet
resource "aws_security_group" "app" {
  name        = "lab-app-sg"
  description = "App servers in the private subnet"
  vpc_id      = aws_vpc.lab.id
  tags        = { Name = "lab-app-sg" }
}

# Inbound: app port, only from inside the VPC
resource "aws_vpc_security_group_ingress_rule" "app_from_vpc" {
  security_group_id = aws_security_group.app.id
  ip_protocol       = "tcp"
  from_port         = 8000
  to_port           = 8000
  cidr_ipv4         = aws_vpc.lab.cidr_block
}

# Outbound: everything
resource "aws_vpc_security_group_egress_rule" "app_all_out" {
  security_group_id = aws_security_group.app.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
