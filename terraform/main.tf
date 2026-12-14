
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Find the latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# Reuse your manually created IAM role
data "aws_iam_role" "cloudwatch_role" {
  name = var.iam_role_name
}

# EC2 needs an instance profile to use the existing role
resource "aws_iam_instance_profile" "uc09_profile" {
  name = "UC09-EC2-Instance-Profile"
  role = data.aws_iam_role.cloudwatch_role.name
}

# Reuse the key pair created in AWS Console
data "aws_key_pair" "uc09_key" {
  key_name = var.key_name
}

# Security group
resource "aws_security_group" "uc09_sg" {
  name        = "UC09-Monitoring-SG"
  description = "Allow website HTTP and restricted SSH"

  ingress {
    description = "HTTP website"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH from my IP only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "UC09-Monitoring-SG"
    Project = "UC09"
  }
}

# EC2 instance
resource "aws_instance" "uc09_server" {
  ami                  = data.aws_ami.amazon_linux.id
  instance_type        = var.instance_type
  key_name             = data.aws_key_pair.uc09_key.key_name
  iam_instance_profile = aws_iam_instance_profile.uc09_profile.name

  subnet_id = aws_default_subnet.uc09_subnet.id

  vpc_security_group_ids = [
    aws_security_group.uc09_sg.id
  ]

  user_data = file("${path.module}/userdata.sh")

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
  }

  tags = {
    Name    = "UC09-Monitoring-Server"
    Project = "UC09"
  }
}


# Get available Availability Zones
data "aws_availability_zones" "available" {
  state = "available"
}

# Create a default subnet in the first available AZ
resource "aws_default_subnet" "uc09_subnet" {
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name    = "UC09-Monitoring-Subnet"
    Project = "UC09"
  }
}
