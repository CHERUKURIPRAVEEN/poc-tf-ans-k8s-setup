#----------------------------------- Common Variables ---------------------------------------#

variable "region" {
  description = "region details"
  type        = string
  default     = "us-east-1"
}

variable "description" {
  description = "Description for which the security group is being created."
  type        = string

  validation {
    condition     = length(trimspace(var.description)) >= 10
    error_message = "Description must contain at least 10 characters."
  }
}

variable "tags" {
  description = "default tags"
  type        = map(string)
  default = {
    "env" = "POC"
  }
}

variable "environment" {
  description = "Environment"
  type        = string
  default     = "Dev"
}

variable "application" {
  description = "Application tag value for the EC2 instance. Minimum of 8 characters."
  type        = string

  validation {
    condition     = length(var.application) <= 7
    error_message = "application value should be maximum of 7 characters"
  }
}

variable "application_code" {
  description = "Application code for the EC2 instance. Minimum of 8 characters."
  type        = string

  validation {
    condition     = length(var.application_code) <= 3
    error_message = "application code should be maximum of 3 characters"
  }
}

variable "nat_gateway_mode" {
  description = "NAT gateway deployment mode. Supported values are none, single and per_az. If null, legacy NAT gateway variables are used."
  type        = string
  default     = null
  nullable    = true

  # Validate supported NAT gateway modes.
  validation {
    condition = var.nat_gateway_mode == null ? true : contains(
      ["none", "single", "per_az"],
      var.nat_gateway_mode
    )

    error_message = "nat_gateway_mode must be none, single or per_az."
  }
}

variable "owner" {
  description = "Email address of the EC2 instance owner."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._%+-]+@veen\\.com$", var.owner))
    error_message = "Owner email must be a valid @veen.com address."
  }
}

variable "app_owner" {
  description = "Email address of the application owner."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._%+-]+@veen\\.com$", var.app_owner))
    error_message = "Application owner email must be a valid @veen.com address."
  }
}

variable "project" {
  description = "Project for which EC2 instance is being created"
  type        = string
  default     = ""

  validation {
    condition     = length(var.project) <= 7 || var.project == ""
    error_message = "Project value should be maximum of 7 characters or empty"
  }
}

variable "environment_code" {
  description = "Environment code for the EC2 instance. Possible values: 'Dev','Qa','Stage','PreProd','Production'"
  type        = string
  default     = "D1"

  validation {
    condition     = length(var.environment_code) == 2
    error_message = "Environment code should be 'D1','Q1','S1','S2','SX','P1','P2','PX','PR','PD'"
  }
}

#-------------------------------------- VPC Variables -----------------------------------------#
variable "vpc_name" {
  description = "vpc name"
  type        = string
  default     = "VPC_BY_TF"
}

variable "cidr_block" {
  description = "CIDR range"
  type        = string
  default     = "10.1.0.0/16"
}

variable "enable_dns_hostnames" {
  description = "dns hostname enable"
  type        = bool
  default     = false
}

variable "public_subnets" {
  description = " A list of map avaliability_zones, cidr_block for each availability zone inside vpc"
  type = list(object({
    availability_zone = string
    cidr_block        = string
  }))
  default = []
}

variable "private_dns_hostname_type_on_launch" {
  description = "Private host name on launch"
  type        = string
  default     = "ip-name"
}

variable "map_public_ip_on_launch" {
  description = "Public IP on launch"
  type        = bool
  default     = false
}

variable "private_subnets" {
  description = " A list of map avaliability_zones, cidr_block for each availability zone inside vpc"
  type = list(object({
    availability_zone = string
    cidr_block        = string
  }))
  default = []
}

#-------------------------------------- EC2 Variables -----------------------------------------#
variable "k8s_ec2_config" {
  description = "Common configuration for Kubernetes EC2 instances"

  type = object({
    ami_name                     = string
    ami_owner                    = string
    instance_role                = string
    backup                       = string
    key_pair                     = string
    detailed_monitoring          = bool
    ebs_optimized                = bool
    required_public_subnet_name  = string
    required_private_subnet_name = string
    user_data_template_name      = string
  })
}

variable "k8s_nodes" {
  description = "Kubernetes control plane and worker node configuration"

  type = map(object({
    application         = string
    application_code    = string
    description         = string
    availability_zone   = string
    instance_type       = string
    os_disk_size        = number
    number_of_instances = number
    node_role           = string
  }))

  validation {
    condition = alltrue([
      for node in values(var.k8s_nodes) :
      contains(["control_plane", "worker"], node.node_role)
    ])

    error_message = "Node role must be control_plane or worker."
  }

  validation {
    condition = alltrue([
      for node in values(var.k8s_nodes) :
      node.number_of_instances >= 1 &&
      node.number_of_instances <= 99 &&
      floor(node.number_of_instances) == node.number_of_instances
    ])

    error_message = "Instance count must be an integer between 1 and 99."
  }

  validation {
    condition = length(distinct([
      for node in values(var.k8s_nodes) :
      upper(node.application_code)
    ])) == length(var.k8s_nodes)

    error_message = "Application codes must be unique."
  }

  validation {
    condition = anytrue([
      for node in values(var.k8s_nodes) :
      node.node_role == "control_plane"
    ])

    error_message = "At least one control plane is required."
  }

  validation {
    condition = anytrue([
      for node in values(var.k8s_nodes) :
      node.node_role == "worker"
    ])

    error_message = "At least one worker node is required."
  }
}

# #-------------------------------------- SG Variables -----------------------------------------#

variable "k8s_security_groups" {
  description = "Security group configuration for Kubernetes nodes"

  type = map(object({
    application      = string
    application_code = string
    description      = string

    ingress_rules = list(object({
      protocol    = string
      from_port   = number
      to_port     = number
      cidr_ipv4   = string
      description = string
    }))

    egress_rules = list(object({
      protocol    = string
      from_port   = number
      to_port     = number
      cidr_ipv4   = string
      description = string
    }))
  }))

  validation {
    condition = (
      contains(keys(var.k8s_security_groups), "control_plane") &&
      contains(keys(var.k8s_security_groups), "worker")
    )

    error_message = "Both control_plane and worker security groups must be defined."
  }
}

variable "k8s_ingress_rules" {
  description = "Internal Kubernetes security group communication rules"

  type = map(object({
    target      = string
    source      = string
    protocol    = string
    from_port   = number
    to_port     = number
    description = string
  }))

  validation {
    condition = alltrue([
      for rule in values(var.k8s_ingress_rules) :
      contains(["control_plane", "worker"], rule.target) &&
      contains(["control_plane", "worker"], rule.source)
    ])

    error_message = "Source and target must be control_plane or worker."
  }

  validation {
    condition = alltrue([
      for rule in values(var.k8s_ingress_rules) :
      contains(["tcp", "udp"], rule.protocol) &&
      rule.from_port >= 0 &&
      rule.to_port <= 65535 &&
      rule.from_port <= rule.to_port
    ])

    error_message = "Invalid protocol or port range."
  }
}