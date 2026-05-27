# VPC
resource "aws_vpc" "main_vpc" {
  cidr_block = var.vpc_cidr

  tags = {
    Name = "placemux-scalable-vpc"
  }
}

# Public Subnet
resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.main_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet"
  }
}

# Private Subnet
resource "aws_subnet" "private_subnet" {
  vpc_id            = aws_vpc.main_vpc.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "ap-south-1b"

  tags = {
    Name = "private-subnet"
  }
}

# Load Balancer Security Group
resource "aws_security_group" "alb_sg" {
  name   = "alb-security-group"
  vpc_id = aws_vpc.main_vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Auto Scaling Launch Template
resource "aws_launch_template" "app_template" {
  name_prefix   = "placemux-template"
  image_id      = "ami-0f5ee92e2d63afc18"
  instance_type = "t3.medium"
}

# Auto Scaling Group
resource "aws_autoscaling_group" "app_asg" {
  desired_capacity = 2
  max_size         = 6
  min_size         = 2

  vpc_zone_identifier = [
    aws_subnet.public_subnet.id
  ]

  launch_template {
    id      = aws_launch_template.app_template.id
    version = "$Latest"
  }
}

# Application Load Balancer
resource "aws_lb" "application_lb" {
  name               = "placemux-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb_sg.id
  ]

  subnets = [
    aws_subnet.public_subnet.id
  ]
}

# RDS PostgreSQL
resource "aws_db_instance" "postgres_db" {
  allocated_storage   = 20
  engine              = "postgres"
  instance_class      = "db.t3.medium"
  db_name             = "placemuxdb"
  username            = "admin"
  password            = "SecurePassword123"
  publicly_accessible = false
  skip_final_snapshot = true

  multi_az = true
}

# Redis Cache
resource "aws_elasticache_cluster" "redis_cache" {
  cluster_id           = "placemux-redis"
  engine               = "redis"
  node_type            = "cache.t3.micro"
  num_cache_nodes      = 1
  parameter_group_name = "default.redis7"
}