# TechUStart: servidor de desarrollo en Azure con Terraform

Script de Terraform que crea una **máquina virtual Linux (Ubuntu Server)** en Azure, con acceso web por el **puerto 80** y **Apache instalado automáticamente** al encender (`custom_data`). La versión del proveedor de Azure está bloqueada (`~> 4.0`) para que el script no se rompa con actualizaciones futuras.

## Recursos que crea

```
Grupo de recursos (rg-techustart-dev)
├── Red virtual 10.0.0.0/16
│   └── Subred 10.0.1.0/24
├── IP pública estática (Standard)
├── Grupo de seguridad de red: solo HTTP (80) entrante
├── Interfaz de red: subred + IP pública + NSG
└── VM Linux Ubuntu 22.04 (Standard_B1s), llave SSH, Apache vía custom_data
```

## Archivos

| Archivo | Contenido |
|---|---|
| `variables.tf` | `azure_region` (eastus) y `tamano_vm` (Standard_B1s) |
| `main.tf` | Bloque terraform (versiones), provider, recursos y outputs |
| `scripts/install_apache.sh` | Script Bash que instala Apache y crea la página de inicio |
| `.terraform.lock.hcl` | Versión exacta del proveedor (se genera con `terraform init` y se sube al repo) |

## Requisitos (Windows, PowerShell)

```powershell
winget install Hashicorp.Terraform
winget install Microsoft.AzureCLI
```

Cerrar y abrir PowerShell, y verificar:

```powershell
terraform -version
az version
```

Cuenta de Azure: **Azure for Students** (https://azure.microsoft.com/free/students) con el correo institucional.

Llave SSH (si no existe `~/.ssh/id_rsa.pub`):

```powershell
ssh-keygen -t rsa -b 4096
```

## Uso

```powershell
cd terraform-azure
az login
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Al terminar, Terraform muestra:

```
Outputs:
ip_publica = "x.x.x.x"
url_web    = "http://x.x.x.x"
```

Abrir la URL en el navegador (Apache puede tardar 1–3 minutos en quedar instalado después de crear la VM).

Cambiar valores sin editar el código:

```powershell
terraform apply -var="azure_region=eastus2" -var="tamano_vm=Standard_B2s"
```

## Eliminar todo (para no gastar crédito)

```powershell
terraform destroy
```

## Notas de seguridad

- El NSG abre **solo el puerto 80**. El puerto 22 (SSH) queda cerrado desde internet; la VM tiene configurada la llave SSH, pero para entrar habría que agregar una regla temporal limitada a la IP propia.
- Se usa autenticación por llave SSH (`disable_password_authentication = true`), no contraseña.
- El archivo de estado (`terraform.tfstate`) no se sube al repositorio (`.gitignore`) porque puede contener datos sensibles.
