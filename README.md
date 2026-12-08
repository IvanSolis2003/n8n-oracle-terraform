# n8n en Oracle Cloud (Always Free) con Terraform

Infraestructura como código para tener [n8n](https://n8n.io), una herramienta de automatización, en un servidor propio con HTTPS y respaldos, usando el nivel gratuito de Oracle Cloud.

Un solo `terraform apply` crea la red, el servidor y las reglas de acceso; el servidor se configura solo en su primer arranque.

## Tecnologías

| Parte | Tecnologías |
|---|---|
| Infraestructura | Terraform, Oracle Cloud (red, cómputo, IP pública) |
| Servidor | Ubuntu 24.04, cloud-init, Docker Compose |
| Aplicación | n8n, PostgreSQL 16 o SQLite |
| Acceso | Caddy con certificado HTTPS automático, SSH limitado a una IP |

## Arquitectura

```mermaid
flowchart LR
    U[Usuario] -->|HTTPS| C[Caddy]
    A[Administrador] -->|SSH desde una IP| S
    subgraph S[Servidor en Oracle Cloud]
        C --> N[n8n]
        N --> D[(PostgreSQL o SQLite)]
        B[Respaldo diario] --> D
    end
```

## Dos despliegues

El repositorio define dos servidores independientes en el mismo estado de Terraform:

| | A1 (ARM) | Micro |
|---|---|---|
| Archivos | `compute.tf`, `cloud-init.yaml.tftpl` | `compute_micro.tf`, `cloud-init-micro.yaml.tftpl` |
| Tamaño | `VM.Standard.A1.Flex` (hasta 2 OCPU, 12 GB) | `VM.Standard.E2.1.Micro` (1 GB) |
| Servicios | n8n + PostgreSQL 16 + Caddy | n8n con SQLite + Caddy |
| Dominio | variable `domain` | variable `domain_micro` |
| Estado | A la espera de capacidad en la región | En producción |

La A1 gratuita suele responder `Out of host capacity`. Para conseguirla sin insistir a mano uso [oci-a1-retry](https://github.com/IvanSolis2003/oci-a1-retry), una función en AWS que lo reintenta cada 15 minutos.

## Requisitos

- Terraform 1.5 o superior
- Cuenta de Oracle Cloud con API key configurada en `~/.oci/config`
- Llave SSH pública (`~/.ssh/id_ed25519.pub`)
- Un dominio propio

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

3. Crear el registro A del dominio hacia la IP del output `public_ip` y esperar de 3 a 5 minutos al primer arranque.
4. Conectarse con `ssh ubuntu@<IP>` y revisar `docker ps` (deben aparecer `postgres`, `n8n` y `caddy`).

## Cuidados

- Un `terraform apply` completo también intenta crear la A1. Para tocar solo la micro, usar `-target`.
- La A1 la crea la función de AWS por la API de Oracle, no Terraform. Al aparecer, importarla con `terraform import` antes de volver a aplicar, o se intentará crear otra con el mismo nombre. Antes de aplicar, guardar en `terraform.tfvars` el `ocpus` y `memory_gb` conseguidos.
- La A1 usa una IP pública efímera, porque la cuenta no admite otra IP reservada además de la de la micro. Se conserva al reiniciar y se pierde si se termina el servidor.
- La clave de cifrado debe ser la misma que la del n8n de origen para poder importar credenciales.
- `cloud-init` y la imagen están protegidos con `ignore_changes`: cambiarlos no recrea el servidor.
- `terraform.tfvars`, `terraform.tfstate*` y `tfplan` contienen secretos y no deben subirse a Git.
- La regla SSH solo permite `my_ip_cidr`. Si cambia la IP, actualizarla y aplicar con `-target=oci_core_security_list.n8n`.

## Respaldos y actualización

Cada día a las 03:00 se guarda un respaldo en `/opt/n8n/backups`, con 7 días de retención: PostgreSQL en la A1 y la carpeta `n8n_data` (SQLite) en la micro.

Cambiar `n8n_version` no actualiza un servidor ya creado. Se hace por SSH:

1. Entrar al servidor y ejecutar `/opt/n8n/backup.sh`.
2. Cambiar la versión de la imagen en `/opt/n8n/docker-compose.yml`.
3. `docker compose pull n8n && docker compose up -d n8n`.
4. Esperar unos minutos (migración de la base) y comprobar `https://<dominio>/healthz`.
5. Actualizar `n8n_version` en `terraform.tfvars`.

## Autor

**Iván Solís** · [Portafolio](https://dev.iasmtech.com) · [GitHub](https://github.com/IvanSolis2003)
