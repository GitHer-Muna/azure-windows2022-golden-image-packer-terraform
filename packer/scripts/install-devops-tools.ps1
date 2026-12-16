$ErrorActionPreference = "Stop"
Write-Output "[INFO] Starting Golden Image DevOps Tools Installation..."

function Refresh-EnvPath {
  $machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
  $userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
  $env:PATH = "$machinePath;$userPath"
}

# 1. Install Chocolatey
Write-Output "[INFO] Installing Chocolatey..."
Set-ExecutionPolicy Bypass -Scope Process -Force
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
Refresh-EnvPath

# 2. Install DevOps Tools via Chocolatey
Write-Output "[INFO] Installing Git..."
choco install git -y --no-progress
Refresh-EnvPath

Write-Output "[INFO] Installing Terraform CLI..."
choco install terraform -y --no-progress
Refresh-EnvPath

Write-Output "[INFO] Installing Packer CLI..."
choco install packer -y --no-progress
Refresh-EnvPath

# 3. Verification
Write-Output "[INFO] Verifying installed software versions..."
& "C:\Program Files\Git\cmd\git.exe" --version
& terraform --version
& packer --version

Write-Output "[INFO] Setup complete! Ready for Sysprep."

# 4. Generalize the image before Packer captures it.
Write-Output "[INFO] Waiting for Azure VM Guest Agent services..."
foreach ($name in @("RdAgent", "WindowsAzureGuestAgent")) {
  $service = Get-Service -Name $name -ErrorAction Stop
  $service.WaitForStatus([System.ServiceProcess.ServiceControllerStatus]::Running, [TimeSpan]::FromMinutes(10))
}

Write-Output "[INFO] Running Sysprep generalization..."
$sysprep = Start-Process -FilePath "$env:SystemRoot\System32\Sysprep\Sysprep.exe" `
  -ArgumentList "/oobe", "/generalize", "/quiet", "/quit", "/mode:vm" -PassThru

if (-not $sysprep.WaitForExit(900000)) {
  throw "Sysprep timed out. Check C:\Windows\System32\Sysprep\Panther\setuperr.log."
}
if ($sysprep.ExitCode -ne 0) {
  throw "Sysprep failed with exit code $($sysprep.ExitCode). Check C:\Windows\System32\Sysprep\Panther\setuperr.log."
}

$deadline = (Get-Date).AddMinutes(10)
do {
  $state = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State").ImageState
  if ($state -eq "IMAGE_STATE_GENERALIZE_RESEAL_TO_OOBE") {
    Write-Output "[INFO] Sysprep completed: $state"
    exit 0
  }
  Start-Sleep -Seconds 10
} while ((Get-Date) -lt $deadline)

throw "Sysprep did not reach the generalized state. Last state: $state. Check C:\Windows\System32\Sysprep\Panther\setuperr.log."