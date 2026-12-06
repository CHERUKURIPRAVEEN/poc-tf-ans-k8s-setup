#------------------------------------------ Global Variables --------------------------------------------------------#
project_name = "VEENTECH"
application  = "K8S_DEV"
project      = "VEEN"
backup       = "NonProd"
owner        = "praveen.cherukuri@veen.com"
app_owner    = "praveen.cherukuri@veen.com"
description  = "This is a test EC2 instance created by Terraform module"

application_code = "K8"
#------------------------------------------ VPC Variables --------------------------------------------------------#
region                              = "us-east-1"
environment                         = "Dev"
environment_code                    = "D1"
vpc_name                            = "MANAGEMENT_VPC"
cidr_block                          = "10.10.0.0/16"
enable_dns_hostnames                = true
private_dns_hostname_type_on_launch = "ip-name"
map_public_ip_on_launch             = true
nat_gateway_mode                    = "single" # "none", "single", "per_az"
public_subnets = [
  { availability_zone = "us-east-1a", cidr_block = "10.10.1.0/24" },
  { availability_zone = "us-east-1b", cidr_block = "10.10.2.0/24" },
  { availability_zone = "us-east-1c", cidr_block = "10.10.3.0/24" }
]
private_subnets = [
  { availability_zone = "us-east-1a", cidr_block = "10.10.10.0/24" },
  { availability_zone = "us-east-1b", cidr_block = "10.10.11.0/24" },
  { availability_zone = "us-east-1c", cidr_block = "10.10.12.0/24" }
]

# #------------------------------------------ EC2 Variables --------------------------------------------------------#
# ami_name                     = "Jenkins-Server-Image"
# os_disk_size                 = 30
# instance_type                = "t3.micro"
# required_vpc_name            = "MANAGEMENT_VPC"
# availability_zone            = "us-east-1a"
# user_data_template_name      = "userdata"
# key_pair                     = "tf-key-pair"
# number_of_instances          = 1
# required_public_subnet_name  = "public"
# required_private_subnet_name = ""
# instance_role                = "V-EC2-SSM"
# security_groups              = ["sg-045d4080fe4ec036e"]
# servers_details = {
#   server1 = {
#     instance_type                = "t3.micro"
#     os_disk_size                 = 30
#     key_pair                     = "tf-key-pair"
#     required_public_subnet_name  = "public"
#     required_private_subnet_name = ""
#     availability_zone            = "us-east-1a"
#   }
# }

#------------------------------------------ SG Variables --------------------------------------------------------#
# Kubernetes Security Groups
k8s_security_groups = {

  control_plane = {
    application      = "K8SCP"
    application_code = "KCP"
    description      = "Kubernetes Control Plane Security Group"

    ingress_rules = []

    egress_rules = [
      {
        protocol    = "-1"
        from_port   = 0
        to_port     = 0
        cidr_ipv4   = "0.0.0.0/0"
        description = "Allow outbound traffic"
      }
    ]
  }

  worker = {
    application      = "K8SWN"
    application_code = "KWN"
    description      = "Kubernetes Worker Node Security Group"

    ingress_rules = []

    egress_rules = [
      {
        protocol    = "-1"
        from_port   = 0
        to_port     = 0
        cidr_ipv4   = "0.0.0.0/0"
        description = "Allow outbound traffic"
      }
    ]
  }
}

# Kubernetes Internal Communication
k8s_ingress_rules = {

  api_from_workers = {
    target      = "control_plane"
    source      = "worker"
    protocol    = "tcp"
    from_port   = 6443
    to_port     = 6443
    description = "Kubernetes API from workers"
  }

  api_from_control_plane = {
    target      = "control_plane"
    source      = "control_plane"
    protocol    = "tcp"
    from_port   = 6443
    to_port     = 6443
    description = "Kubernetes API from control plane"
  }

  etcd = {
    target      = "control_plane"
    source      = "control_plane"
    protocol    = "tcp"
    from_port   = 2379
    to_port     = 2380
    description = "ETCD internal communication"
  }

  kubelet_control_plane = {
    target      = "control_plane"
    source      = "control_plane"
    protocol    = "tcp"
    from_port   = 10250
    to_port     = 10250
    description = "Control plane kubelet"
  }

  kubelet_worker = {
    target      = "worker"
    source      = "control_plane"
    protocol    = "tcp"
    from_port   = 10250
    to_port     = 10250
    description = "Worker kubelet"
  }

  vxlan_control_plane = {
    target      = "control_plane"
    source      = "control_plane"
    protocol    = "udp"
    from_port   = 4789
    to_port     = 4789
    description = "Calico VXLAN control plane"
  }

  vxlan_workers_to_control_plane = {
    target      = "control_plane"
    source      = "worker"
    protocol    = "udp"
    from_port   = 4789
    to_port     = 4789
    description = "Calico VXLAN from workers"
  }

  vxlan_control_plane_to_workers = {
    target      = "worker"
    source      = "control_plane"
    protocol    = "udp"
    from_port   = 4789
    to_port     = 4789
    description = "Calico VXLAN from control plane"
  }

  vxlan_worker_to_worker = {
    target      = "worker"
    source      = "worker"
    protocol    = "udp"
    from_port   = 4789
    to_port     = 4789
    description = "Calico VXLAN between workers"
  }
}