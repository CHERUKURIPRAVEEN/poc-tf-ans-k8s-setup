#------------------------------------------VPC Module--------------------------------------------------------#
module "vpc_main" {
  source                              = "git::https://github.com/CHERUKURIPRAVEEN/aws-vpc-module.git?ref=v0.22.0"
  region                              = var.region
  owner                               = var.owner
  app_owner                           = var.app_owner
  application                         = var.application
  application_code                    = var.application_code
  description                         = var.description
  vpc_name                            = var.vpc_name
  cidr_block                          = var.cidr_block
  enable_dns_hostnames                = var.enable_dns_hostnames
  public_subnets                      = var.public_subnets
  private_subnets                     = var.private_subnets
  private_dns_hostname_type_on_launch = var.private_dns_hostname_type_on_launch
  map_public_ip_on_launch             = var.map_public_ip_on_launch
  environment                         = var.environment
  nat_gateway_mode                    = var.nat_gateway_mode
  tags                                = var.tags
}


#-----------------------------------Existing VPC---------------------------------------------#
data "aws_vpc" "k8s" {
  id = module.vpc_main.vpc_id
}


#-----------------------------------Control Plane Security Group--------------------------------#
module "k8s_control_plane_sg" {
  source = "git::https://github.com/CHERUKURIPRAVEEN/aws-sg-module.git?ref=v0.8.0"

  region            = var.region
  environment       = var.environment
  environment_code  = var.environment_code
  project           = var.project
  application       = var.k8s_security_groups["control_plane"].application
  application_code  = var.k8s_security_groups["control_plane"].application_code
  description       = var.k8s_security_groups["control_plane"].description
  owner             = var.owner
  app_owner         = var.app_owner
  required_vpc_name = data.aws_vpc.k8s.tags["Name"]
  ingress_rules     = var.k8s_security_groups["control_plane"].ingress_rules
  egress_rules      = var.k8s_security_groups["control_plane"].egress_rules

  tags = merge(var.tags, {
    node_role = "control-plane"
  })
}


#-----------------------------------Worker Node Security Group--------------------------------#
module "k8s_worker_sg" {
  source = "git::https://github.com/CHERUKURIPRAVEEN/aws-sg-module.git?ref=v0.8.0"

  region            = var.region
  environment       = var.environment
  environment_code  = var.environment_code
  project           = var.project
  application       = var.k8s_security_groups["worker"].application
  application_code  = var.k8s_security_groups["worker"].application_code
  description       = var.k8s_security_groups["worker"].description
  owner             = var.owner
  app_owner         = var.app_owner
  required_vpc_name = data.aws_vpc.k8s.tags["Name"]
  ingress_rules     = var.k8s_security_groups["worker"].ingress_rules
  egress_rules      = var.k8s_security_groups["worker"].egress_rules

  tags = merge(var.tags, {
    node_role = "worker"
  })
}

#-----------------------------------Security Group ID Mapping--------------------------------#
locals {
  k8s_sg_ids = {
    control_plane = module.k8s_control_plane_sg.security_group_id
    worker        = module.k8s_worker_sg.security_group_id
  }
}

#-----------------------------------Kubernetes Internal Communication----------------------#
resource "aws_vpc_security_group_ingress_rule" "k8s" {
  for_each = var.k8s_ingress_rules

  security_group_id            = local.k8s_sg_ids[each.value.target]
  referenced_security_group_id = local.k8s_sg_ids[each.value.source]
  ip_protocol                  = each.value.protocol
  from_port                    = each.value.from_port
  to_port                      = each.value.to_port
  description                  = each.value.description

  tags = merge(var.tags, {
    Name = each.key
  })
}


#----------------------------------------Kubernetes EC2 Instances---------------------------------#
module "k8s_ec2" {
  source = "git::https://github.com/CHERUKURIPRAVEEN/aws-ec2-module.git?ref=v0.26.0"

  for_each = var.k8s_nodes

  # Common tags
  region           = var.region
  environment      = var.environment
  environment_code = var.environment_code
  project          = var.project
  owner            = var.owner
  app_owner        = var.app_owner

  # Node-specific configuration
  application         = each.value.application
  application_code    = each.value.application_code
  description         = each.value.description
  availability_zone   = each.value.availability_zone
  instance_type       = each.value.instance_type
  os_disk_size        = each.value.os_disk_size
  number_of_instances = each.value.number_of_instances

  # AMI configuration
  ami_name  = var.k8s_ec2_config.ami_name
  ami_owner = var.k8s_ec2_config.ami_owner

  # IAM and instance configuration
  instance_role       = var.k8s_ec2_config.instance_role
  backup              = var.k8s_ec2_config.backup
  key_pair            = var.k8s_ec2_config.key_pair
  detailed_monitoring = var.k8s_ec2_config.detailed_monitoring
  ebs_optimized       = var.k8s_ec2_config.ebs_optimized

  # Network configuration
  required_vpc_name = data.aws_vpc.k8s.tags["Name"]

  required_public_subnet_name  = var.k8s_ec2_config.required_public_subnet_name
  required_private_subnet_name = var.k8s_ec2_config.required_private_subnet_name

  # Dynamic security group selection
  security_groups = [
    local.k8s_sg_ids[each.value.node_role]
  ]

  # Additional tags
  tags = merge(var.tags, {
    node_role = each.value.node_role
    node_name = each.key
  })
}