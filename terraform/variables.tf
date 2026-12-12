variable "region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "boutique"
}

variable "cluster_name" {
  type    = string
  default = "boutique-cluster"
}

variable "k8s_version" {
  type    = string
  default = "1.33"
}

variable "node_instance_type" {
  type    = string
  default = "t3.medium"
}

variable "my_ip_cidr" {
  type        = string
  description = "Your public IP in CIDR form, e.g. 41.40.1.2/32 (find it at https://checkip.amazonaws.com)"
}
