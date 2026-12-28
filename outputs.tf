output "vpc_id" {
  value = aws_vpc.main.id
}

output "subnet_id" {
  value = aws_subnet.public.id
}

output "instance_id" {
  value = aws_instance.main.id
}

output "instance_public_ip" {
  value = aws_instance.main.public_ip
}

output "ami_id" {
  value     = aws_instance.main.ami
  sensitive = true
}

output "s3_bucket_name" {
  value = aws_s3_bucket.main.bucket
}

output "allowed_ssh_cidr" {
  value = local.my_ip_cidr
}

output "ssh_command" {
  value = "ssh -i \"${trimsuffix(pathexpand(var.public_key_path), ".pub")}\" ec2-user@${aws_instance.main.public_ip}"
}
