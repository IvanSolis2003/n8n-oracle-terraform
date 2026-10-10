data "oci_core_images" "ubuntu_micro" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "24.04"
  shape                    = "VM.Standard.E2.1.Micro"
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_instance" "n8n_micro" {
  compartment_id      = var.compartment_ocid
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  display_name        = "n8n-micro"
  shape               = "VM.Standard.E2.1.Micro"

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu_micro.images[0].id
    boot_volume_size_in_gbs = 50
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = false
  }

  metadata = {
    ssh_authorized_keys = file(var.ssh_public_key_path)
    user_data = base64encode(templatefile("${path.module}/cloud-init-micro.yaml.tftpl", {
      domain             = var.domain_micro
      n8n_version        = var.n8n_version
      n8n_encryption_key = var.n8n_encryption_key
    }))
  }

  lifecycle {
    ignore_changes = [source_details[0].source_id, metadata["user_data"]]
  }
}

data "oci_core_vnic_attachments" "n8n_micro" {
  compartment_id = var.compartment_ocid
  instance_id    = oci_core_instance.n8n_micro.id
}

data "oci_core_private_ips" "n8n_micro" {
  vnic_id = data.oci_core_vnic_attachments.n8n_micro.vnic_attachments[0].vnic_id
}

resource "oci_core_public_ip" "n8n_micro" {
  compartment_id = var.compartment_ocid
  display_name   = "n8n-micro-ip"
  lifetime       = "RESERVED"
  private_ip_id  = data.oci_core_private_ips.n8n_micro.private_ips[0].id
}
