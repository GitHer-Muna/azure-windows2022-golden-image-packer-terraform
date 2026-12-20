
packer {
  required_plugins {
    azure = {
      source  = "github.com/hashicorp/azure"
      version = "~> 2.0"
    }
  }
}

variable "subscription_id" {
  type    = string
  default = ""
}

variable "image_version" {
  type    = string
  default = "1.0.5"
}

source "azure-arm" "windows" {
  use_azure_cli_auth = true
  subscription_id    = var.subscription_id

  os_type         = "Windows"
  image_publisher = "MicrosoftWindowsServer"
  image_offer     = "WindowsServer"
  image_sku       = "2022-Datacenter-g2"
  image_version   = "latest"

  build_resource_group_name = "rg-packer-build"
  vm_size                   = "Standard_D2s_v3"

  communicator   = "winrm"
  winrm_use_ssl  = true
  winrm_insecure = true
  winrm_username = "packer"
  winrm_timeout  = "30m"

  shared_image_gallery_destination {
    subscription        = var.subscription_id
    resource_group      = "rg-packer-gallery"
    gallery_name        = "gal_devops_images"
    image_name          = "win-golden-devops"
    image_version       = var.image_version
    replication_regions = ["eastus"]
  }

  azure_tags = {
    Environment = "DevOps"
    Purpose     = "Golden-Windows-Image"
    CreatedBy   = "Packer"
    Docker      = "Installed"
  }
}



build {
  sources = ["source.azure-arm.windows"]

  # 1. Enable Windows Containers
  provisioner "powershell" {
    script = "./scripts/install-windows-containers.ps1"
  }

  # 2. Restart Windows
  provisioner "windows-restart" {
    restart_timeout = "30m"
  }

  # 3. Install Docker Engine
  provisioner "powershell" {
    script = "./scripts/install-docker.ps1"
  }

  # 4. Install Git, Terraform and Packer.
  # This script runs Sysprep, so it must remain last.
  provisioner "powershell" {
    script = "./scripts/install-iis.ps1"
  }

  provisioner "powershell" {
    script = "./scripts/install-devops-tools.ps1"
  }
}
