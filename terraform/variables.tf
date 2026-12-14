
variable "aws_region" {
  default = "ap-south-1"
}

variable "instance_type" {
  default = "t2.micro"
}

variable "iam_role_name" {
  default = "UC09-EC2-CloudWatch-Role"
}

variable "key_name" {
  default = "UC09-key"
}

variable "ssh_cidr" {
  description = "59.145.191.142/32"
  type        = string
}
