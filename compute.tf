data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_ocid
}

data "oci_core_images" "ubuntu" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "24.04"
  shape                    = "VM.Standard.A1.Flex"
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "random_password" "postgres" {
  length  = 32
  special = false
}

resource "oci_core_instance" "n8n" {
  compartment_id      = var.compartment_ocid
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  display_name        = "n8n"
  shape               = "VM.Standard.A1.Flex"

  shape_config {
    ocpus         = var.ocpus
    memory_in_gbs = var.memory_gb
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu.images[0].id
    boot_volume_size_in_gbs = 100
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = false
  }

  metadata = {
    ssh_authorized_keys = file(var.ssh_public_key_path)
    user_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
      domain             = var.domain
      n8n_version        = var.n8n_version
      n8n_encryption_key = var.n8n_encryption_key
      postgres_password  = random_password.postgres.result
    }))
  }

  lifecycle {
    ignore_changes = [source_details[0].source_id, metadata["user_data"]]
  }
}

data "oci_core_vnic_attachments" "n8n" {
  compartment_id = var.compartment_ocid
  instance_id    = oci_core_instance.n8n.id
}

data "oci_core_private_ips" "n8n" {
  vnic_id = data.oci_core_vnic_attachments.n8n.vnic_attachments[0].vnic_id
}

resource "oci_core_public_ip" "n8n" {
  compartment_id = var.compartment_ocid
  display_name   = "n8n-ip"
  lifetime       = "RESERVED"
  private_ip_id  = data.oci_core_private_ips.n8n.private_ips[0].id
}