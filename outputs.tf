# VPC ID
output "vpc_id" {
  value = aws_vpc.main.id
}

# Public subnet IDs
output "public_subnet_ids" {
  value = [
    aws_subnet.public_1.id,
    aws_subnet.public_2.id
  ]
}

# Private subnet IDs
output "private_subnet_ids" {
  value = [
    aws_subnet.private_1.id,
    aws_subnet.private_2.id
  ]
}

# NAT Gateway public IP
output "nat_gateway_public_ip" {
  value = aws_eip.nat_eip.public_ip
}

# EC2 Instance ID
output "instance_id" {
  value = aws_instance.web_server.id
}

# EC2 Public IP
output "instance_public_ip" {
  value = aws_instance.web_server.public_ip
}

# Nginx website URL
output "website_url" {
  value = "http://${aws_instance.web_server.public_ip}"
}

# Secrets Manager ARN
output "ssh_secret_arn" {
  value = aws_secretsmanager_secret.ssh_secret.arn
}

output "alb_dns_name" {
  value = aws_lb.web_alb.dns_name
}

output "alb_website_url" {
  value = "https://app.${var.domain_name}"
}

output "route53_zone_id" {
  value = aws_route53_zone.main.zone_id
}

output "alb_certificate_arn" {
  value = aws_acm_certificate.alb_cert.arn
}

output "s3_bucket_name" {
  value = aws_s3_bucket.website.bucket
}

output "cloudfront_distribution_id" {
  value = aws_cloudfront_distribution.website_cdn.id
}

output "cloudfront_domain_name" {
  value = aws_cloudfront_distribution.website_cdn.domain_name
}

output "static_website_url" {
  value = "https://site.${var.domain_name}"
}

output "eks_cluster_name" {
  value = aws_eks_cluster.main.name
}

output "eks_cluster_endpoint" {
  value = aws_eks_cluster.main.endpoint
}

output "eks_node_group_name" {
  value = aws_eks_node_group.workers.node_group_name
}

output "eks_node_group_status" {
  value = aws_eks_node_group.workers.status
}