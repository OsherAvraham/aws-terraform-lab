resource "aws_ecr_repository" "hello" {
  name                 = "hello-service"
  image_tag_mutability = "IMMUTABLE" # a pushed tag can never be overwritten
  force_delete         = true        # lab: let destroy delete a repo that still has images

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = { Project = "aws-terraform-lab" }
}

resource "aws_ecr_lifecycle_policy" "hello" {
  repository = aws_ecr_repository.hello.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep only the last 5 images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 5
      }
      action = { type = "expire" }
    }]
  })
}
