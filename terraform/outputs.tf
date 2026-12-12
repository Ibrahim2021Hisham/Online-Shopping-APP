output "bastion_public_ip" {
  value = aws_instance.bastion.public_ip
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "region" {
  value = var.region
}
