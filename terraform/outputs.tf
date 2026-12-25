output "instance_id" {
    value = aws_instance.observability_host.id
}
output "ssm_transfer_bucket" {
    value = aws_s3_bucket.ssm_transfer.bucket
}
output "grafana_port_forward_cmd" {
    value = "aws ssm start-session --target ${aws_instance.observability_host.id} --document-name AWS-StartProtForwardingSession --parameters '{\"portNumber\":[\"3001\"],\"localPortNumber\":[\"3001\"]}'"
}