#------------------------------------------VPC Module--------------------------------------------------------#
module "vpc_main" {
  source                              = "git::https://github.com/CHERUKURIPRAVEEN/aws-vpc-module.git?ref=v0.18.0"
  region                              = var.region
  application                         = var.application
  application_code                    = var.application_code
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
  source = "git::https://github.com/CHERUKURIPRAVEEN/aws-sg-module.git?ref=master"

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
  source = "git::https://github.com/CHERUKURIPRAVEEN/aws-sg-module.git?ref=master"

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