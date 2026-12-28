variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name prefix applied to all resources."
  type        = string
  default     = "free-tier-lab"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet."
  type        = string
  default     = "10.0.1.0/24"
}

variable "instance_type" {
  description = "Free-tier eligible instance type. t3.micro is eligible on both the legacy 12-month free tier and the newer credit-based free plan."
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB (free tier covers up to 30 GiB of gp2/gp3 total)."
  type        = number
  default     = 8

  validation {
    condition     = var.root_volume_size <= 30
    error_message = "Keep the root volume at or below 30 GiB to stay within the free tier."
  }
}

variable "public_key_path" {
  description = "Path to the SSH public key to install on the instance. The matching private key is the same path without .pub."
  type        = string
  default     = "~/.ssh/free-tier-lab-key.pub"
}

variable "my_ip_cidr" {
  description = "Your laptop's public IP in CIDR form (e.g. 203.0.113.10/32). Leave empty to auto-detect."
  type        = string
  default     = ""
}
