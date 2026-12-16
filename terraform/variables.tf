variable "resource_group_name" {
  type        = string
  description = "Resource group for deploying DevOps VMs"
  default     = "rg-packer-build"
}

variable "gallery_resource_group_name" {
  type        = string
  description = "Resource group where Azure Compute Gallery resides"
  default     = "rg-packer-gallery"
}

variable "gallery_name" {
  type    = string
  default = "gal_devops_images"
}

variable "image_name" {
  type    = string
  default = "win-golden-devops"
}

variable "image_version" {
  type    = string
  default = "1.0.3"
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "vm_name" {
  type    = string
  default = "vm-devops-golden"
}

variable "admin_username" {
  type    = string
  default = "devopsadmin"
}

variable "admin_password" {
  type        = string
  sensitive   = true
  description = "Password for the Windows VM admin account"
}