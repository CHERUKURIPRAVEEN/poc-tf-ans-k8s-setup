output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc_main.vpc_id
}

output "k8s_control_plane_sg_id" {
  description = "Kubernetes Control Plane Security Group ID"
  value       = module.k8s_control_plane_sg.security_group_id
}

output "k8s_worker_sg_id" {
  description = "Kubernetes Worker Security Group ID"
  value       = module.k8s_worker_sg.security_group_id
}

output "k8s_security_group_ids" {
  description = "Map of Kubernetes security group IDs"
  value       = local.k8s_sg_ids
}

output "k8s_nodes" {
  description = "Kubernetes node details for Ansible inventory"

  value = {
    for key, node in module.k8s_ec2 : key => {
      node_role      = var.k8s_nodes[key].node_role
      instance_ids   = node.instance_ids
      instance_names = node.instance_names
      private_ips    = node.private_ips
      private_dns    = node.private_dns
    }
  }
}