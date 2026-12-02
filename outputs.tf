output "public_ip" {
  value = oci_core_instance.n8n.public_ip
}

output "ssh" {
  value = "ssh ubuntu@${oci_core_instance.n8n.public_ip}"
}

output "public_ip_micro" {
  value = oci_core_public_ip.n8n_micro.ip_address
}

output "ssh_micro" {
  value = "ssh ubuntu@${oci_core_public_ip.n8n_micro.ip_address}"
}