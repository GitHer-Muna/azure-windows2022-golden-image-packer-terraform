$ErrorActionPreference = "Stop"

Write-Output "=========================================="
Write-Output " Enabling Windows Containers Feature"
Write-Output "=========================================="

Write-Output "[INFO] Checking Windows Containers feature..."

$feature = Get-WindowsFeature -Name Containers

if (-not $feature.Installed) {
    Write-Output "[INFO] Installing Windows Containers feature..."

    $result = Install-WindowsFeature -Name Containers -ErrorAction Stop

    if (-not $result.Success) {
        throw "Windows Containers feature installation failed."
    }
}
else {
    Write-Output "[INFO] Windows Containers feature is already installed."
}

# Verify the feature
$feature = Get-WindowsFeature -Name Containers

if (-not $feature.Installed) {
    throw "Windows Containers feature installation verification failed."
}

Write-Output "[SUCCESS] Windows Containers feature is installed."

if ($result -and $result.RestartNeeded -eq "Yes") {
    Write-Output "[INFO] Windows restart is required."
}

Write-Output "[SUCCESS] Feature installation step completed."
