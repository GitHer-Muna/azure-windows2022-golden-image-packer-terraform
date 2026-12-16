output "vm_name" {
  value       = azurerm_windows_virtual_machine.vm.name
  description = "The name of the deployed Golden VM"
}

output "public_ip" {
  value       = azurerm_public_ip.pip.ip_address
  description = "The public IP address of the deployed VM (RDP on port 3389)"
}

output "admin_username" {
  value = var.admin_username
}