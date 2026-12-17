data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

data "azurerm_shared_image_version" "golden_image" {
  name                = var.image_version
  image_name          = var.image_name
  gallery_name        = var.gallery_name
  resource_group_name = var.gallery_resource_group_name
}

resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-devops-golden"
  address_space       = ["10.0.0.0/16"]
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  tags = {
    Environment = "DevOps"
    GoldenImage = "${var.image_name}:${var.image_version}"
  }
}

resource "azurerm_subnet" "subnet" {
  name                 = "snet-devops"
  resource_group_name  = data.azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-devops-golden"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  # Allow Remote Desktop
  security_rule {
    name                       = "Allow-RDP"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Allow HTTP traffic
  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 1010
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Allow HTTPS traffic
  security_rule {
    name                       = "Allow-HTTPS"
    priority                   = 1020
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = {
    Environment = "DevOps"
    GoldenImage = "${var.image_name}:${var.image_version}"
  }
}

resource "azurerm_public_ip" "pip" {
  name                = "pip-devops-golden"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = {
    Environment = "DevOps"
    GoldenImage = "${var.image_name}:${var.image_version}"
  }
}

resource "azurerm_network_interface" "nic" {
  name                = "nic-devops-golden"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }

  tags = {
    Environment = "DevOps"
    GoldenImage = "${var.image_name}:${var.image_version}"
  }
}

resource "azurerm_network_interface_security_group_association" "nsg_assoc" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

resource "azurerm_windows_virtual_machine" "vm" {
  name                = var.vm_name
  computer_name       = "vm-devops-gld"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  size                = "Standard_D2s_v3"
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  source_image_id     = data.azurerm_shared_image_version.golden_image.id

  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  boot_diagnostics {}

  tags = {
    Environment = "DevOps"
    GoldenImage = "${var.image_name}:${var.image_version}"
  }
}

resource "azurerm_virtual_machine_extension" "configure_iis" {
  name                       = "configure-iis-website"
  virtual_machine_id         = azurerm_windows_virtual_machine.vm.id
  publisher                  = "Microsoft.Compute"
  type                       = "CustomScriptExtension"
  type_handler_version       = "1.10"
  auto_upgrade_minor_version = true


  settings = jsonencode({
    fileUris = [
      "https://raw.githubusercontent.com/GitHer-Muna/azure-windows2022-golden-image-packer-terraform/feature/iis-website-ssl/packer/scripts/configure-iis-website.ps1"
    ]

    commandToExecute = "powershell.exe -ExecutionPolicy Bypass -File configure-iis-website.ps1 -PublicIp ${azurerm_public_ip.pip.ip_address}"
  })

  depends_on = [
    azurerm_windows_virtual_machine.vm,
    azurerm_network_interface_security_group_association.nsg_assoc
  ]
}