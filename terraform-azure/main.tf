# =========================================================
# 1. Configuración de Terraform (bloqueo de versiones)
#    "~> 4.0" acepta 4.x pero nunca 5.0: una actualización
#    mayor del proveedor no puede romper este script.
# =========================================================
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

# =========================================================
# 2. Proveedor de Azure
#    La suscripción se toma de la variable de entorno
#    ARM_SUBSCRIPTION_ID (ver README).
# =========================================================
provider "azurerm" {
  features {}
}

# =========================================================
# 3. Grupo de recursos
# =========================================================
resource "azurerm_resource_group" "rg" {
  name     = "rg-techustart-dev"
  location = var.azure_region
}

# =========================================================
# 4. Red básica: red virtual, subred e IP pública
# =========================================================
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-techustart-dev"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "snet-web"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "pip" {
  name                = "pip-techustart-web"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# =========================================================
# 5. Grupo de seguridad de red: solo HTTP (puerto 80) entrante
# =========================================================
resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-techustart-web"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "Allow-HTTP-80"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# =========================================================
# 6. Interfaz de red: vinculada a la subred y a la IP pública
# =========================================================
resource "azurerm_network_interface" "nic" {
  name                = "nic-techustart-web"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "ipconfig-web"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }
}

# Aplica las reglas del NSG a la tarjeta de red de la VM
resource "azurerm_network_interface_security_group_association" "nic_nsg" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# =========================================================
# 7. Máquina virtual Linux (Ubuntu Server de Canonical)
# =========================================================
resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "vm-techustart-web"
  resource_group_name   = azurerm_resource_group.rg.name
  location              = azurerm_resource_group.rg.location
  size                  = var.tamano_vm
  admin_username        = "azureuser"
  network_interface_ids = [azurerm_network_interface.nic.id]

  # Credenciales SSH básicas: llave pública del usuario (sin contraseña)
  disable_password_authentication = true
  admin_ssh_key {
    username   = "azureuser"
    public_key = file(pathexpand("~/.ssh/id_rsa.pub"))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # 8. Automatización: script Bash codificado en Base64.
  #    Al encender, la VM instala Apache automáticamente.
  #    (replace quita los saltos de línea de Windows por si acaso)
  custom_data = base64encode(replace(file("${path.module}/scripts/install_apache.sh"), "\r\n", "\n"))

  depends_on = [azurerm_network_interface_security_group_association.nic_nsg]
}

# =========================================================
# 9. Output: IP pública de la VM
# =========================================================
output "ip_publica" {
  description = "Dirección IP pública asignada a la VM"
  value       = azurerm_public_ip.pip.ip_address
}

output "url_web" {
  description = "URL para abrir Apache en el navegador"
  value       = "http://${azurerm_public_ip.pip.ip_address}"
}
