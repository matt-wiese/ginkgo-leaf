# A private ECR repository for one image, in one account (ADR 0015).
resource "aws_ecr_repository" "this" {
  name = var.name

  # A tag (the commit SHA) can never be moved to a different image.
  image_tag_mutability = "IMMUTABLE"

  # Scanning is set once for the whole registry (aws_ecr_registry_scanning_configuration
  # in the environment's root), because AWS is retiring the per-repository setting.

  encryption_configuration {
    encryption_type = "AES256"
  }
}

resource "aws_ecr_lifecycle_policy" "this" {
  repository = aws_ecr_repository.this.name

  # Rules run in priority order. A rule matching "any" tag status must come last.
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Delete untagged images after a day"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 1
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep only the ${var.keep_images} most recent images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = var.keep_images
        }
        action = { type = "expire" }
      },
    ]
  })
}
