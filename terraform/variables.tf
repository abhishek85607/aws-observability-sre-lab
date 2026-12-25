variable "aws_region" {
    type = string
    default = "us-east-1"
}

variable "project_prefix" {
    type = string
    default = "obs-sre-lab"
}
variable "instance_type" {
    type = string
    default = "c7i-flex.large"
}