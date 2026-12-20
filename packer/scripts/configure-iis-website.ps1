param(
    [Parameter(Mandatory = $true)]
    [string]$PublicIp
)

$ErrorActionPreference = "Stop"

Write-Output "[INFO] Configuring IIS website..."

Import-Module WebAdministration

# Start IIS
Set-Service -Name W3SVC -StartupType Automatic
Start-Service -Name W3SVC

# Create sample website
$websitePath = "C:\inetpub\wwwroot"

$html = @"
<!DOCTYPE html>
<html>
<head>
    <title>Windows DevOps Golden Image</title>
</head>
<body>
    <h1>Welcome to the Windows DevOps Golden Image!</h1>
    <p>Hosted on Windows Server 2022 using IIS.</p>
    <p>Provisioned using Packer and Terraform on Microsoft Azure.</p>
</body>
</html>
"@

Set-Content -Path "$websitePath\index.html" -Value $html -Encoding UTF8

Start-Website -Name "Default Web Site"

Write-Output "[INFO] Creating self-signed certificate..."

$cert = New-SelfSignedCertificate `
    -Subject "CN=$PublicIp" `
    -TextExtension @("2.5.29.17={text}IPAddress=$PublicIp") `
    -CertStoreLocation "Cert:\LocalMachine\My" `
    -KeyAlgorithm RSA `
    -KeyLength 2048 `
    -KeyExportPolicy NonExportable `
    -NotAfter (Get-Date).AddYears(1) `
    -Type SSLServerAuthentication

Write-Output "[INFO] Configuring HTTPS..."

New-WebBinding `
    -Name "Default Web Site" `
    -Protocol "https" `
    -Port 443 `
    -IPAddress "*"

$httpsBinding = Get-WebBinding `
    -Name "Default Web Site" `
    -Protocol "https" `
    -Port 443

$httpsBinding.AddSslCertificate($cert.Thumbprint, "My")

Write-Output "[INFO] Restarting IIS..."
iisreset

Write-Output "[SUCCESS] IIS website and HTTPS configured."
