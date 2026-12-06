#----------------------------------- Common Variables ---------------------------------------#

variable "region" {
  description = "region details"
  type        = string
  default     = "us-east-1"
}

variable "tags" {
  description = "default tags"
  type        = map(string)
  default = {
    "env" = "Dev"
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

# variable "ami_name" {
#   description = "AMI Name"
#   type        = string
#   default     = "ubuntu"
# }

# variable "backup" {
#   description = "Backup to which the EC2 instance belongs. Possible values: 'N/A', 'NonProd', 'Prod'"
#   type        = string
#   default     = "N/A"

#   validation {
#     condition     = contains(["N/A", "NonProd", "Prod"], var.backup)
#     error_message = "Backup must be only these values 'N/A', 'NonProd', 'Prod'."
#   }
# }

# variable "description" {
#   description = "Description for which EC2 instance is being created"
#   type        = string

#   validation {
#     condition     = length(var.description) > 9
#     error_message = "Description value should be minimum of 10 characters"
#   }
# }

# variable "required_vpc_name" {
#   description = "vpc name"
#   type        = string
#   default     = "MANAGEMENT_VPC"

#   validation {
#     condition     = contains(["MANAGEMENT_VPC", "DEV_VPC", "STAGE_VPC", "PREPROD_VPC", "PRODUCTION_VPC"], var.required_vpc_name)
#     error_message = "VPC name should be one of the allowed values."
#   }
# }

# variable "instance_role" {
#   description = "Instance role for the EC2 instance"
#   type        = string
#   default     = null
# }

# variable "number_of_instances" {
#   description = "Number of EC2 instances to be created."
#   type        = number
#   default     = 1

#   validation {
#     condition     = can(regex("^[0-9]{1,2}$", var.number_of_instances))
#     error_message = "Number of instances value should be number."
#   }
# }

# variable "user_data_template_name" {
#   description = "Name of the user data template file (without extension)"
#   type        = string
#   default     = "userdata"
# }

# variable "servers_details" {
#   description = "Application server definitions"
#   type = map(object({
#     instance_type                = string
#     os_disk_size                 = number
#     required_public_subnet_name  = string
#     required_private_subnet_name = string
#     availability_zone            = string
#     key_pair                     = string
#   }))
# }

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