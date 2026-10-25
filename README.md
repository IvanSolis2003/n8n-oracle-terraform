# n8n en Oracle Cloud (Always Free) con Terraform

Despliega una VM `VM.Standard.A1.Flex` (Ubuntu 24.04) con n8n, Postgres 16 y Caddy (HTTPS automático), todo con Docker Compose instalado por `cloud-init`.

## Requisitos

- Terraform 1.5 o superior
- Cuenta de Oracle Cloud con API key configurada en `~/.oci/config`
- Llave SSH pública (`~/.ssh/id_ed25519.pub`)
- Un dominio con registro A hacia la IP pública del output `public_ip`

## Uso

1. Crear `terraform.tfvars` (no se sube a Git):

   ```hcl
   region              = "sa-santiago-1"
   compartment_ocid    = "<OCID del tenancy>"
   ssh_public_key_path = "C:/Users/<usuario>/.ssh/id_ed25519.pub"
   my_ip_cidr          = "<tu IP pública>/32"
   domain              = "n8n2.ejemplo.com"
   domain_micro        = "n8n.ejemplo.com"
   n8n_version         = "2.44.6"
   n8n_encryption_key  = "<encryptionKey de n8n>"
   ```

2. Ejecutar:

   ```powershell
   terraform init
   terraform validate
   terraform plan -out=tfplan
   terraform apply tfplan
   ```

3. Crear el registro A del dominio hacia `public_ip` y esperar 3 a 5 minutos al primer arranque.
4. Conectarse con `ssh ubuntu@<IP>` y revisar `docker ps` (deben aparecer `postgres`, `n8n` y `caddy`).

## Notas

- La clave de cifrado debe ser la misma que la del n8n de origen para poder importar credenciales.
- Si el `apply` falla con `Out of host capacity`, reintentar más tarde.
- Respaldo diario de Postgres a las 03:00 en `/opt/n8n/backups` (7 días de retención).
- `cloud-init` y la imagen están protegidos con `ignore_changes`: cambiarlos no recrea la VM.
- `terraform.tfvars`, `terraform.tfstate*` y `tfplan` contienen secretos y no deben subirse a Git.
