# EKS Cluster Module
# INTENTIONAL: Contains security misconfigurations for demonstration
# DO NOT use in production

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
  }
}

# EKS Cluster
# INTENTIONAL: Public endpoint accessible from 0.0.0.0/0
resource "aws_eks_cluster" "main" {
  name     = var.cluster_name
  role_arn = aws_iam_role.cluster.arn
  version  = var.cluster_version

  vpc_config {
    subnet_ids              = var.private_subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = true
    # INTENTIONAL VULNERABILITY: Public endpoint accessible from anywhere
    # Should restrict to specific CIDR blocks or VPN
    public_access_cidrs = ["0.0.0.0/0"] # Should be restricted
  }

  # Enable API authentication mode to support access entries
  # API_AND_CONFIG_MAP allows both access entries and legacy aws-auth ConfigMap
  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true # Required to prevent cluster replacement
  }

  # INTENTIONAL: Secrets encryption disabled
  # Should use KMS encryption for etcd
  # encryption_config {
  #   provider {
  #     key_arn = aws_kms_key.eks.arn
  #   }
  #   resources = ["secrets"]
  # }

  # COST SAVING: Disable expensive logging (was costing $25-28/day!)
  # Only enable essential logs for cost savings
  # Original (expensive): api, audit, authenticator, controllerManager, scheduler
  enabled_cluster_log_types = [
    # "api",           # DISABLED - Very verbose, expensive
    # "audit",         # DISABLED - Most expensive log type
    # "authenticator", # DISABLED - Can be verbose
    # "controllerManager", # DISABLED
    # "scheduler"       # DISABLED
  ]

  # INTENTIONAL: Log retention only 7 days (should be 90+ days)
  # No KMS encryption for logs
  # NOTE: With logging disabled, retention doesn't matter for cost
  depends_on = [
    aws_cloudwatch_log_group.cluster,
    aws_iam_role_policy_attachment.cluster_AmazonEKSClusterPolicy,
    aws_iam_role_policy_attachment.cluster_AmazonEKSVPCResourceController,
  ]

  tags = merge(
    var.tags,
    {
      Name = var.cluster_name
      Note = "INTENTIONALLY INSECURE - For demonstration only"
    }
  )
}

# CloudWatch Log Group for EKS
# INTENTIONAL: Short retention, no encryption
resource "aws_cloudwatch_log_group" "cluster" {
  name              = "/aws/eks/${var.cluster_name}/cluster"
  retention_in_days = 7 # INTENTIONAL: Should be 90+ days for compliance

  # INTENTIONAL: No KMS encryption
  # kms_key_id = aws_kms_key.cloudwatch.arn
}

# IAM Role for EKS Cluster
resource "aws_iam_role" "cluster" {
  name = "${var.cluster_name}-cluster-role"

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

  tags = var.tags
}

# Attach required policies
resource "aws_iam_role_policy_attachment" "cluster_AmazonEKSClusterPolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.cluster.name
}

resource "aws_iam_role_policy_attachment" "cluster_AmazonEKSVPCResourceController" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSVPCResourceController"
  role       = aws_iam_role.cluster.name
}

# EKS Node Group
# INTENTIONAL: IMDSv1 enabled, overly permissive IAM role
resource "aws_eks_node_group" "main" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${var.cluster_name}-nodes"
  node_role_arn   = aws_iam_role.nodes.arn
  subnet_ids      = var.private_subnet_ids
  instance_types  = [var.node_instance_type]

  scaling_config {
    desired_size = var.node_desired_size
    max_size     = var.node_max_size
    min_size     = var.node_min_size
  }

  # INTENTIONAL VULNERABILITY: IMDSv1 enabled
  # Attack Vector: SSRF in application → IMDSv1 → steal IAM credentials
  # Real-world: Capital One breach (2019)
  remote_access {
    ec2_ssh_key               = var.key_pair_name
    source_security_group_ids = [aws_security_group.node_group.id]
  }

  # INTENTIONAL: Update config allows IMDSv1
  update_config {
    max_unavailable = 1
  }

  # INTENTIONAL: No disk encryption
  # disk_size = 20
  # Should enable encryption with KMS

  depends_on = [
    aws_iam_role_policy_attachment.nodes_AmazonEKSWorkerNodePolicy,
    aws_iam_role_policy_attachment.nodes_AmazonEKS_CNI_Policy,
    aws_iam_role_policy_attachment.nodes_AmazonEC2ContainerRegistryReadOnly,
    aws_iam_role_policy_attachment.nodes_AmazonEKSVPCResourceController,
  ]

  tags = merge(
    var.tags,
    {
      Name = "${var.cluster_name}-nodes"
    }
  )
}

# Launch template for node group (to enable IMDSv2 requirement)
# INTENTIONAL: We're NOT using this to keep IMDSv1 enabled
# resource "aws_launch_template" "nodes" {
#   name = "${var.cluster_name}-nodes"
#   ...
#   metadata_options {
#     http_tokens = "required" # IMDSv2 only
#   }
# }

# IAM Role for EKS Nodes
# INTENTIONAL: Overly permissive managed policy
resource "aws_iam_role" "nodes" {
  name = "${var.cluster_name}-node-role"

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

  tags = var.tags
}

# INTENTIONAL: Attach PowerUserAccess managed policy
# This gives nodes excessive permissions
# Should use least privilege custom policy
resource "aws_iam_role_policy_attachment" "nodes_PowerUserAccess" {
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess" # INTENTIONAL: Too permissive
  role       = aws_iam_role.nodes.name
}

# Required EKS node policies
resource "aws_iam_role_policy_attachment" "nodes_AmazonEKSWorkerNodePolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.nodes.name
}

resource "aws_iam_role_policy_attachment" "nodes_AmazonEKS_CNI_Policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.nodes.name
}

resource "aws_iam_role_policy_attachment" "nodes_AmazonEC2ContainerRegistryReadOnly" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.nodes.name
}

resource "aws_iam_role_policy_attachment" "nodes_AmazonEKSVPCResourceController" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSVPCResourceController"
  role       = aws_iam_role.nodes.name
}

# Security Group for Node Group
# INTENTIONAL: Allows all traffic between nodes
resource "aws_security_group" "node_group" {
  name        = "${var.cluster_name}-node-sg"
  description = "Security group for EKS node group"
  vpc_id      = var.vpc_id

  # INTENTIONAL: Allow all traffic between nodes
  # Should use network policies to restrict pod-to-pod traffic
  ingress {
    description = "All traffic from nodes"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  # Allow traffic from cluster
  ingress {
    description     = "Traffic from EKS cluster"
    from_port       = 1025
    to_port         = 65535
    protocol        = "tcp"
    security_groups = [aws_eks_cluster.main.vpc_config[0].cluster_security_group_id]
  }

  # Allow ALB traffic to pods (port 8080)
  # INTENTIONAL: Allows traffic from ALB security groups
  # ALB Controller creates security groups dynamically, so we allow from VPC CIDR
  # Production should use specific security group rules or network policies
  ingress {
    description = "Allow ALB traffic to application pods"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.main.cidr_block]  # Allow from entire VPC (includes ALB)
  }

  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.cluster_name}-node-sg"
    }
  )
}

# OIDC Provider for IRSA (IAM Roles for Service Accounts)
# EKS creates the OIDC issuer URL, but the IAM OIDC Provider resource must be created separately
# This enables IRSA (IAM Roles for Service Accounts) for pods
resource "aws_iam_openid_connect_provider" "cluster" {
  url = aws_eks_cluster.main.identity[0].oidc[0].issuer

  client_id_list = ["sts.amazonaws.com"]

  thumbprint_list = [
    "9e99a48a9960b14926bb7f3b02e22da2b0ab7280", # AWS Root CA thumbprint
  ]

  tags = merge(
    var.tags,
    {
      Name = "${var.cluster_name}-oidc-provider"
    }
  )

  depends_on = [aws_eks_cluster.main]
}

# VPC Data Source (to get CIDR block for security group rules)
data "aws_vpc" "main" {
  id = var.vpc_id
}

# Security Group for EKS Cluster
# This is created automatically, but we reference it
data "aws_security_group" "cluster" {
  id = aws_eks_cluster.main.vpc_config[0].cluster_security_group_id
}

# EKS Access Entry for GitHub Actions IAM Role
# Grants the GitHub Actions role permission to authenticate to the cluster
resource "aws_eks_access_entry" "github_actions" {
  count             = var.github_actions_role_arn != "" ? 1 : 0
  cluster_name      = aws_eks_cluster.main.name
  principal_arn     = var.github_actions_role_arn
  kubernetes_groups = []
  type              = "STANDARD"

  depends_on = [aws_eks_cluster.main]
}

# Associate access policy with the access entry
# Grants cluster admin access to the GitHub Actions role
resource "aws_eks_access_policy_association" "github_actions" {
  count         = var.github_actions_role_arn != "" ? 1 : 0
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = var.github_actions_role_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
  access_scope {
    type       = "cluster"
    namespaces = []
  }

  depends_on = [aws_eks_access_entry.github_actions]
}

