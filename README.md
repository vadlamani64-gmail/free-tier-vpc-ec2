# Free Tier VPC + EC2 + S3 (Terraform)

Creates a small AWS lab environment that stays within the AWS Free Tier: a VPC with one public subnet, an EC2 instance you can SSH into from your laptop, and a private S3 bucket the instance can use.

## What gets created

| File | Resources |
|---|---|
| `network.tf` | VPC (`10.0.0.0/16`), public subnet (`10.0.1.0/24`), internet gateway, route table (`0.0.0.0/0` → IGW), network ACL, security group, S3 gateway VPC endpoint |
| `ec2.tf` | Amazon Linux 2023 `t3.micro` instance with an 8 GiB encrypted gp3 root volume, AWS key pair uploaded from your local SSH public key, IAM role + instance profile for bucket access |
| `s3.tf` | Private S3 bucket (random name suffix), public access blocked, SSE-S3 (AES256) encryption |
| `variables.tf` | Input variables and defaults |
| `outputs.tf` | IDs, public IP, bucket name, and a ready-made `ssh_command` |
| `versions.tf` | Terraform and provider versions, AWS provider with default tags |

## Network security

SSH is allowed only from your laptop's public IP. By default the IP is detected automatically from `https://checkip.amazonaws.com`.

**Security group** (stateful):
- Inbound: TCP 22 from your IP
- Outbound: all traffic

**Network ACL** (stateless, so return traffic has to be allowed explicitly):

| Direction | Rule | Port(s) | Source / destination | Purpose |
|---|---|---|---|---|
| Inbound | 100 | 22 | Your IP | SSH |
| Inbound | 110 | 1024–65535 | `0.0.0.0/0` | Responses to outbound requests (package updates, S3, AWS APIs) |
| Outbound | 100 | 80 | `0.0.0.0/0` | HTTP |
| Outbound | 110 | 443 | `0.0.0.0/0` | HTTPS |
| Outbound | 120 | 1024–65535 | Your IP | SSH replies back to the laptop |

## Free Tier choices

- **`t3.micro`** qualifies under both the older 12-month free tier and the newer credit-based free plan.
- **CPU credits set to `standard`**, so the instance can't run up CPU surplus charges.
- **No NAT gateway and no Elastic IP**, since neither is free.
- **Detailed monitoring is off.**
- **Root volume capped at 30 GiB** by a validation rule (the free tier covers 30 GiB of EBS).
- **S3 versioning is off**, so old object versions don't use up the 5 GB of free storage.
- **SSE-S3 encryption** instead of KMS, which would add request charges.
- **S3 gateway endpoint** is free and keeps EC2-to-S3 traffic on the AWS network.

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.5 or later
- [AWS CLI](https://aws.amazon.com/cli/) configured with credentials (`aws configure`)
- An OpenSSH client (built into Windows 10/11)
- An SSH key pair at `~/.ssh/free-tier-lab-key` (see below)

## SSH key (one-time setup)

Terraform does not generate a key. It uploads your existing public key, so the same private key works for every instance and is kept when you run `terraform destroy`. The private key never goes into the Terraform state.

If you don't have the key yet, create it once (Command Prompt):

```
ssh-keygen -t ed25519 -f "%USERPROFILE%\.ssh\free-tier-lab-key"
```

This creates `free-tier-lab-key` (private) and `free-tier-lab-key.pub` (public) in your `.ssh` folder. Keep the private key safe: if you lose it, you can't log in to instances built with it. To use a different key, set `public_key_path` in `terraform.tfvars`.

## Usage

```powershell
cd free-tier-vpc-ec2
terraform init
terraform plan
terraform apply
```

Then connect:

```powershell
terraform output ssh_command   # prints: ssh -i "C:/Users/<you>/.ssh/free-tier-lab-key" ec2-user@<public-ip>
```

Run the printed command. The default user on Amazon Linux is `ec2-user`.

Get the bucket name on your laptop with `terraform output s3_bucket_name`. On the instance you can then use the bucket directly, without access keys:

```bash
aws s3 cp myfile.txt s3://<bucket-name>/
aws s3 ls s3://<bucket-name>/
```

## Configuration

Copy `terraform.tfvars.example` to `terraform.tfvars` to override defaults.

| Variable | Default | Description |
|---|---|---|
| `aws_region` | `us-east-1` | Region to deploy into |
| `project_name` | `free-tier-lab` | Name prefix for all resources |
| `vpc_cidr` | `10.0.0.0/16` | VPC CIDR block |
| `public_subnet_cidr` | `10.0.1.0/24` | Public subnet CIDR block |
| `instance_type` | `t3.micro` | EC2 instance type (keep it free-tier eligible) |
| `root_volume_size` | `8` | Root volume size in GiB (30 at most) |
| `public_key_path` | `~/.ssh/free-tier-lab-key.pub` | SSH public key to install; the private key is the same path without `.pub` |
| `my_ip_cidr` | `""` (auto-detect) | Your laptop's IP, e.g. `203.0.113.10/32` |

## Outputs

| Output | Description |
|---|---|
| `vpc_id` | VPC ID |
| `subnet_id` | Public subnet ID |
| `instance_id` | EC2 instance ID |
| `instance_public_ip` | Public IP of the instance |
| `ami_id` | AMI used (marked sensitive; view with `terraform output ami_id`) |
| `s3_bucket_name` | Name of the S3 bucket |
| `allowed_ssh_cidr` | IP range allowed to SSH in |
| `ssh_command` | Ready-to-run SSH command |

## Things to know

- **Changing IP:** if your home IP changes, run `terraform apply` again to update the SSH rules, or set `my_ip_cidr` in `terraform.tfvars` to fix it to one address.
- **"Unprotected private key file" error on Windows:** OpenSSH refuses a key that other Windows users or groups can read. A key created with `ssh-keygen` in `.ssh` already has the right permissions. If you copied a key in from elsewhere, fix it (Command Prompt):
  ```
  icacls "%USERPROFILE%\.ssh\free-tier-lab-key" /inheritance:r
  icacls "%USERPROFILE%\.ssh\free-tier-lab-key" /grant:r "%USERNAME%:R"
  ```
  This removes inherited permissions and leaves read-only access for your account alone.
- **Free tier hours:** 750 instance-hours a month, enough for one instance running all the time. Stop the instance when you're not using it to save hours.
- **Public IPv4:** AWS charges for public IPv4 addresses, but the free tier includes 750 hours a month for EC2.
- **Stopping vs. destroying:** a stopped instance keeps its EBS volume (still counted against the 30 GiB). The public IP changes after a stop/start.

## Clean up

```powershell
terraform destroy
```

This removes everything, including the S3 bucket and its contents (`force_destroy = true`). Run it when you're done so nothing outlives your free-tier period.
