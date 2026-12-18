# Q4 - one-time setup for each Windows laptop (admin PowerShell):
#   irm https://raw.githubusercontent.com/USER/cyberops-policy/main/Setup-Target.ps1 | iex
# Turns on Windows remote management (built in, nothing downloads) and adds a shared login: probe / Lab@12345

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host 'Close this and open PowerShell with right-click > Run as administrator.' -ForegroundColor Red
} else {
    Write-Host 'Setting up this laptop for the Q4 probe...' -ForegroundColor Cyan

    Enable-PSRemoting -Force -SkipNetworkProfileCheck | Out-Null
    Set-Item WSMan:\localhost\Client\TrustedHosts -Value * -Force
    Set-NetFirewallRule -Name WINRM-HTTP-In-TCP-PUBLIC -RemoteAddress Any -ErrorAction SilentlyContinue
    New-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System -Name LocalAccountTokenFilterPolicy -Value 1 -PropertyType DWord -Force | Out-Null

    if (Get-LocalUser -Name probe -ErrorAction SilentlyContinue) { net user probe Lab@12345 | Out-Null }
    else { net user probe Lab@12345 /add | Out-Null }
    net localgroup administrators probe /add 2>$null | Out-Null

    $ips = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' }).IPAddress
    Write-Host "`nDone. This laptop is ready." -ForegroundColor Green
    Write-Host "Send this IP to Member 4: $($ips -join ', ')" -ForegroundColor Green
}
