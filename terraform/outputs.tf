output "vpc_id" {
  value = aws_vpc.main_vpc.id
}

output "load_balancer_dns" {
  value = aws_lb.application_lb.dns_name
}