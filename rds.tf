resource "aws_db_subnet_group" "lab" {
  name       = "lab-db-subnets"
  subnet_ids = [aws_subnet.private.id, aws_subnet.private_b.id]
  tags       = { Project = "aws-terraform-lab" }
}

resource "aws_security_group" "db" {
  name        = "lab-db-sg"
  description = "PostgreSQL, only from app servers"
  vpc_id      = aws_vpc.lab.id
  tags        = { Name = "lab-db-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = aws_security_group.db.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  referenced_security_group_id = aws_security_group.app.id
}

resource "aws_db_instance" "lab" {
  identifier     = "lab-postgres"
  engine         = "postgres"
  instance_class = "db.t4g.micro"

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name                     = "labdb"
  username                    = "labadmin"
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.lab.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period = 1    # automated backups enabled (point-in-time recovery)
  skip_final_snapshot     = true # lab only: no final snapshot on destroy
  deletion_protection     = false

  tags = { Project = "aws-terraform-lab" }
}

# The EC2 role can read this one secret only (least privilege)
resource "aws_iam_role_policy" "ec2_read_db_secret" {
  name = "read-db-secret"
  role = aws_iam_role.ec2_ssm.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "secretsmanager:GetSecretValue"
      Resource = aws_db_instance.lab.master_user_secret[0].secret_arn
    }]
  })
}
