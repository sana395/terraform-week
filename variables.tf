variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "terraform-learning"
}

variable "ssh_allowed_cidr" {
  description = "My public IP address in CIDR format"
  type        = string

}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "domain_name" {
  description = "My registered domain name"
  type        = string
}

variable "eks_cluster_name" {
  description = "Name of EKS cluster"
  type        = string
  default     = "learning-eks-cluster"
}

variable "eks_node_instance_type" {
  description = "EC2 instance type for EKS workers"
  type        = string
  default     = "t3.small"
}





