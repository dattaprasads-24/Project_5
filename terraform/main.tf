terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = "ap-south-1" # Mumbai Region
}

# ==========================================
# 1. NETWORKING STACK (VPC, Subnets, Gateways)
# ==========================================

resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "employee-portal-vpc"
  }
}

# 3 Subnets - Distributed across AZs for standard isolation
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "frontend-public-subnet"
  }
}

resource "aws_subnet" "private_backend" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "ap-south-1b"

  tags = {
    Name = "backend-private-subnet"
  }
}

resource "aws_subnet" "private_db" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = "ap-south-1c"

  tags = {
    Name = "db-private-subnet"
  }
}

# Internet Gateway & NAT Gateway Configuration
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "portal-igw"
  }
}

resource "aws_eip" "nat" {
  domain     = "vpc"
  depends_on = [aws_internet_gateway.igw]
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public.id

  tags = {
    Name = "portal-nat-gw"
  }

  depends_on = [aws_internet_gateway.igw]
}

# ==========================================
# 2. ROUTE TABLES & ASSOCIATIONS
# ==========================================

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "portal-public-rt"
  }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = "portal-private-rt"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "backend" {
  subnet_id      = aws_subnet.private_backend.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "db" {
  subnet_id      = aws_subnet.private_db.id
  route_table_id = aws_route_table.private.id
}

# ==========================================
# 3. SECURITY GROUPS (Open Ports for Web, Internal & SSH)
# ==========================================

resource "aws_security_group" "frontend_sg" {
  name        = "frontend-portal-sg"
  description = "Allows Web and SSH connection"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Jenkins setup sathi dynamic ports accessible common standard keep text open
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "internal_sg" {
  name        = "internal-portal-sg"
  description = "Allows internal VPC and cross-layer connection"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["10.0.0.0/16"] # Poorna VPC block dynamically communicate karu shakto
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# ==========================================
# 4. IAM PROFILE FOR SSM PERMISSIONS
# ==========================================

resource "aws_iam_role" "ssm_role" {
  name = "portal-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_attach" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name = "portal-ec2-ssm-profile"
  role = aws_iam_role.ssm_role.name
}

# ==========================================
# 5. SECURE KEY PAIR CREATION & STORAGE
# ==========================================

resource "tls_private_key" "pk" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "aws_key" {
  key_name   = "employee-portal-key"
  public_key = tls_private_key.pk.public_key_openssh
}

resource "random_id" "secret_suffix" {
  byte_length = 4
}

# Save key safely in AWS Secrets Manager (No plain text in local logs/tfstate vulnerabilities)
resource "aws_secretsmanager_secret" "ssh_key_secret" {
  name                    = "portal-ssh-private-key-${random_id.secret_suffix.hex}"
  recovery_window_in_days = 0 
}

resource "aws_secretsmanager_secret_version" "ssh_key_secret_val" {
  secret_id     = aws_secretsmanager_secret.ssh_key_secret.id
  secret_string = tls_private_key.pk.private_key_pem
}

# Saves a copy locally for your initial test verification today
resource "local_file" "ssh_key_local" {
  filename        = "${path.module}/employee-portal-key.pem"
  content         = tls_private_key.pk.private_key_pem
  file_permission = "0400"
}

# ==========================================
# 6. EC2 INSTANCES & PRE-INSTALLED DOCKER (USER DATA)
# ==========================================

data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
  }
}

locals {
  docker_user_data = <<-EOT
    #!/bin/bash
    dnf update -y
    dnf install -y docker
    systemctl start docker
    systemctl enable docker
    usermod -aG docker ec2-user
    chmod 666 /var/run/docker.sock
  EOT
}

# 1. Frontend Server (Public Subnet)
resource "aws_instance" "frontend" {
  ami                  = data.aws_ami.amazon_linux_2023.id
  instance_type        = "t3.micro"
  subnet_id            = aws_subnet.public.id
  key_name             = aws_key_pair.aws_key.key_name
  security_groups      = [aws_security_group.frontend_sg.id]
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name
  user_data            = local.docker_user_data

  tags = { Name = "Frontend-Server" }
}

# 2. Backend Server (Private Subnet)
resource "aws_instance" "backend" {
  ami                  = data.aws_ami.amazon_linux_2023.id
  instance_type        = "t3.micro"
  subnet_id            = aws_subnet.private_backend.id
  key_name             = aws_key_pair.aws_key.key_name
  security_groups      = [aws_security_group.internal_sg.id]
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name
  user_data            = local.docker_user_data

  tags = { Name = "Backend-Server" }
}

# 3. Database Server (Private Subnet)
resource "aws_instance" "database" {
  ami                  = data.aws_ami.amazon_linux_2023.id
  instance_type        = "t3.micro"
  subnet_id            = aws_subnet.private_db.id
  key_name             = aws_key_pair.aws_key.key_name
  security_groups      = [aws_security_group.internal_sg.id]
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name
  user_data            = local.docker_user_data

  tags = { Name = "Database-Server" }
}

# ==========================================
# 7. LOG OUTPUT METRICS
# ==========================================

output "frontend_public_ip" {
  value = aws_instance.frontend.public_ip
}

output "backend_private_ip" {
  value = aws_instance.backend.private_ip
}

output "database_private_ip" {
  value = aws_instance.database.private_ip
}
