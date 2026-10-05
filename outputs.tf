output "public_ip" {
  value = oci_core_public_ip.n8n.ip_address
}

output "ssh" {
  value = "ssh ubuntu@${oci_core_public_ip.n8n.ip_address}"
}