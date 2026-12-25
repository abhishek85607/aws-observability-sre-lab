data "aws_caller_identity" "current" {}

data "aws_vpc" "default" {
    default = true
}

data "aws_subnets" "default" {
    filter {
        name = "vpc-id"
        values = [data.aws_vpc.default.id]
    }
}

data "aws_ami" "ubuntu" {
    most_recent = true
    owners = ["099720109477"] # Canonical

    filter {
        name = "name"
        values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
    }
    filter {
        name = "virtualization-type"
        values = ["hvm"]
    }
}

resource "aws_s3_bucket" "ssm_transfer" {
    bucket = "${var.project_prefix}-ssm-${data.aws_caller_identity.current.account_id}"
    force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "ssm_transfer" {
    bucket = aws_s3_bucket.ssm_transfer.id
    block_public_acls = true
    block_public_policy = true
    ignore_public_acls = true
    restrict_public_buckets = true
}

resource "aws_iam_role" "lab_ec2_role" {
    name = "${var.project_prefix}-ec2-role"

    assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Action = "sts:AssumeRole"
                Effect = "Allow"
                Principal = {
                    Service = "ec2.amazonaws.com"
                }
            }
        ]
    })
}

resource "aws_iam_role_policy_attachment" "ssm" {
    role = aws_iam_role.lab_ec2_role.name
    policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "cloudwatch_read" {
    role = aws_iam_role.lab_ec2_role.name
    policy_arn = "arn:aws:iam::aws:policy/CloudWatchReadOnlyAccess"
}

resource "aws_iam_role_policy" "ssm_s3_access" {
    name = "${var.project_prefix}-ssm-s3-policy"
    role = aws_iam_role.lab_ec2_role.id

    policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Effect = "Allow"
                Action = [
                    "s3:GetObject",
                    "s3:PutObject",
                    "s3:DeleteObject",
                    "s3:ListBucket",
                ]
                Resource = [
                    aws_s3_bucket.ssm_transfer.arn,
                    "${aws_s3_bucket.ssm_transfer.arn}/*"
                ]
            }
        ]
    })
}

resource "aws_iam_instance_profile" "lab_ec2_profile" {
    name = "${var.project_prefix}-ec2-profile"
    role = aws_iam_role.lab_ec2_role.name
}

resource "aws_security_group" "lab_sg" {
    name = "${var.project_prefix}-sg"
    description = "Zero inbound rules - access exclusively via AWS SSM"
    vpc_id = data.aws_vpc.default.id

    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_instance" "observability_host" {
    ami = data.aws_ami.ubuntu.id
    instance_type = var.instance_type
    subnet_id = data.aws_subnets.default.ids[0]
    vpc_security_group_ids = [aws_security_group.lab_sg.id]
    iam_instance_profile = aws_iam_instance_profile.lab_ec2_profile.name
    associate_public_ip_address = true

    metadata_options {
        http_endpoint = "enabled"
        http_tokens = "required" # IMDSv2 enforced
    }

    root_block_device {
        volume_size = 30
        volume_type = "gp3"
        encrypted = true
    }
    tags = {
        Name = "${var.project_prefix}-host"
    }
}