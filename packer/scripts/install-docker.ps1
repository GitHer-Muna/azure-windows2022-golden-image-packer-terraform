$ErrorActionPreference = "Stop"

Write-Output "=========================================="
Write-Output " Installing Docker Engine on Windows Server"
Write-Output "=========================================="

# 1. Verify Windows Containers feature
Write-Output "[INFO] Checking Windows Containers feature..."

$feature = Get-WindowsFeature -Name Containers

if (-not $feature.Installed) {
    throw "Windows Containers feature is not installed."
}

Write-Output "[SUCCESS] Windows Containers feature is enabled."

# 2. Configure TLS for secure downloads
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# 3. Download Microsoft's Docker CE installation script
$installerUrl = "https://raw.githubusercontent.com/microsoft/Windows-Containers/Main/helpful_tools/Install-DockerCE/install-docker-ce.ps1"

$installerPath = Join-Path $env:TEMP "install-docker-ce.ps1"

Write-Output "[INFO] Downloading Microsoft's Docker installation script..."

Invoke-WebRequest `
    -Uri $installerUrl `
    -OutFile $installerPath `
    -UseBasicParsing

if (-not (Test-Path $installerPath)) {
    throw "Docker installation script download failed."
}

Write-Output "[SUCCESS] Docker installation script downloaded."

# 4. Install Docker Engine
# Containers feature has already been enabled and Windows restarted.
Write-Output "[INFO] Installing Docker Engine..."

& $installerPath -NoRestart

# 5. Verify Docker service
Write-Output "[INFO] Checking Docker Windows service..."

$dockerService = Get-Service -Name docker -ErrorAction Stop

if ($dockerService.Status -ne "Running") {
    Start-Service -Name docker
}

Set-Service -Name docker -StartupType Automatic

# Wait for Docker Engine to become available
$timeout = (Get-Date).AddMinutes(5)
$dockerReady = $false

do {
    Start-Sleep -Seconds 5

    $dockerService = Get-Service -Name docker

    if ($dockerService.Status -eq "Running") {
        $dockerReady = $true
    }

} until ($dockerReady -or (Get-Date) -ge $timeout)

if (-not $dockerReady) {
    throw "Docker service failed to start."
}

Write-Output "[SUCCESS] Docker service is running."

# 6. Verify Docker CLI and Engine
Write-Output "[INFO] Verifying Docker version..."

docker version

if ($LASTEXITCODE -ne 0) {
    throw "Docker CLI or Docker Engine verification failed."
}

# 7. Verify Windows container runtime
Write-Output "[INFO] Checking Docker operating system type..."

$dockerOsType = (& docker info --format '{{.OSType}}').Trim()

if ($LASTEXITCODE -ne 0) {
    throw "Unable to retrieve Docker Engine information."
}

if ($dockerOsType -ne "windows") {
    throw "Expected Windows container runtime, found: $dockerOsType"
}

Write-Output "[SUCCESS] Docker Engine is operational."
Write-Output "[SUCCESS] Docker OS Type: $dockerOsType"

# 8. Display Docker information
docker info

Write-Output "=========================================="
Write-Output " Docker installation completed successfully"
Write-Output "=========================================="
