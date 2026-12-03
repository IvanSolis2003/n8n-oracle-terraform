# n8n en Oracle Cloud (Always Free) con Terraform

Este repo define **dos despliegues independientes** en el mismo state de Terraform. Ambos usan Ubuntu 24.04, Caddy (HTTPS automático) y Docker Compose instalado por `cloud-init`.

| | A1 (en espera) | Micro (en producción) |
|---|---|---|
| Archivos | `compute.tf`, `cloud-init.yaml.tftpl` | `compute_micro.tf`, `cloud-init-micro.yaml.tftpl` |
| Shape | `VM.Standard.A1.Flex` (hasta 2 OCPU, 12 GB) | `VM.Standard.E2.1.Micro` (1 GB) |
| Stack | n8n + Postgres 16 + Caddy | n8n con SQLite + Caddy |
| Dominio | variable `domain` | variable `domain_micro` |
| Estado | no existe: se reintenta con una Lambda en AWS por falta de capacidad | creada y en uso |

Cuidados:

- Un `terraform apply` completo también intenta crear la A1. Para tocar solo la micro, usar `-target`.
- La A1 la crea la Lambda de AWS por la API de OCI, no Terraform. Al aparecer, importarla con `terraform import` antes de volver a aplicar, o se intentará crear otra con el mismo nombre. Antes de aplicar, guardar en `terraform.tfvars` el `ocpus` y `memory_gb` conseguidos.
- La A1 usa una IP pública efímera, porque la cuenta no admite otra IP reservada además de la de la micro. Se conserva al reiniciar y se pierde si se termina la VM.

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
- Respaldo diario a las 03:00 en `/opt/n8n/backups` (7 días de retención): Postgres en la A1, carpeta `n8n_data` (SQLite) en la micro.
- `cloud-init` y la imagen están protegidos con `ignore_changes`: cambiarlos no recrea la VM.
- `terraform.tfvars`, `terraform.tfstate*` y `tfplan` contienen secretos y no deben subirse a Git.

## Actualizar n8n

Como el `cloud-init` está protegido con `ignore_changes`, cambiar `n8n_version` no actualiza una VM ya creada. Hay que hacerlo por SSH:

1. Entrar a la VM y correr `/opt/n8n/backup.sh`.
2. Cambiar la versión de la imagen en `/opt/n8n/docker-compose.yml`.
3. `docker compose pull n8n && docker compose up -d n8n`.
4. Esperar unos minutos (migración de base) y comprobar `https://<dominio>/healthz`.
5. Actualizar `n8n_version` en `terraform.tfvars`.

La regla SSH solo permite `my_ip_cidr`. Si cambia la IP, actualizarla y aplicar con `-target=oci_core_security_list.n8n`.
