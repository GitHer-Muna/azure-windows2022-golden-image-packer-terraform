$ErrorActionPreference = "Stop"

Write-Output "[INFO] Installing IIS Web Server..."

$feature = Install-WindowsFeature -Name Web-Server -IncludeManagementTools

if (-not $feature.Success) {
    throw "IIS installation failed."
}

Write-Output "[INFO] Verifying IIS installation..."

$iisService = Get-Service -Name W3SVC -ErrorAction Stop

Set-Service -Name W3SVC -StartupType Automatic

if ($iisService.Status -ne "Running") {
    Start-Service -Name W3SVC
}

Get-WindowsFeature -Name Web-Server

Write-Output "[INFO] IIS installation completed successfully."