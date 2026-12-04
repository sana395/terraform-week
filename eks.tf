
# Create EKS Cluster IAM Role


resource "aws_iam_role" "eks_cluster_role" {
  name = "learning-eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"

        Principal = {
          Service = "eks.amazonaws.com"
        }
      }
    ]
  })
}

# Attach EKS Cluster Policy

resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role = aws_iam_role.eks_cluster_role.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# Create EKS Cluster
resource "aws_eks_cluster" "main" {
  name     = var.eks_cluster_name
  role_arn = aws_iam_role.eks_cluster_role.arn

  vpc_config {
    subnet_ids = [
      aws_subnet.private_1.id,
      aws_subnet.private_2.id
    ]

    endpoint_private_access = true
    endpoint_public_access  = true
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy
  ]

  tags = {
    Name = var.eks_cluster_name
  }
}

# Create Worker Node IAM Role

resource "aws_iam_role" "eks_node_role" {
  name = "learning-eks-node-role"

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

# Attach Worker Node Policies

resource "aws_iam_role_policy_attachment" "worker_node_policy" {
  role = aws_iam_role.eks_node_role.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "worker_cni_policy" {
  role = aws_iam_role.eks_node_role.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "worker_ecr_policy" {
  role = aws_iam_role.eks_node_role.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

# Create Managed Node Group

resource "aws_eks_node_group" "workers" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "learning-worker-nodes"

  node_role_arn = aws_iam_role.eks_node_role.arn

  subnet_ids = [
    aws_subnet.private_1.id,
    aws_subnet.private_2.id
  ]

  instance_types = [
    var.eks_node_instance_type
  ]

  scaling_config {
    desired_size = 2
    min_size     = 1
    max_size     = 3
  }

  depends_on = [
    aws_iam_role_policy_attachment.worker_node_policy,
    aws_iam_role_policy_attachment.worker_cni_policy,
    aws_iam_role_policy_attachment.worker_ecr_policy
  ]

  tags = {
    Name = "learning-eks-worker-nodes"
  }
}

# Output Kubeconfig

output "eks_kubeconfig" {
  value = yamlencode({
    apiVersion = "v1"

    clusters = [
      {
        name = aws_eks_cluster.main.name

        cluster = {
          server = aws_eks_cluster.main.endpoint

          certificate-authority-data = aws_eks_cluster.main.certificate_authority[0].data
        }
      }
    ]

    contexts = [
      {
        name = aws_eks_cluster.main.name

        context = {
          cluster = aws_eks_cluster.main.name
          user    = aws_eks_cluster.main.name
        }
      }
    ]

    current-context = aws_eks_cluster.main.name

    users = [
      {
        name = aws_eks_cluster.main.name

        user = {
          exec = {
            apiVersion = "client.authentication.k8s.io/v1beta1"
            command    = "aws"

            args = [
              "eks",
              "get-token",
              "--cluster-name",
              aws_eks_cluster.main.name,
              "--region",
              var.aws_region
            ]
          }
        }
      }
    ]
  })

  sensitive = true
}