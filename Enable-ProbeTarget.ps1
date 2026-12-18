# Q4 prep - run ONCE on each Windows teammate laptop
# Easiest: double-click TEAMMATE-RUN-ME.bat (keep it in the same folder) and click Yes.
# It turns on SSH so Member 4's probe can run defrag + audit remotely.

$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    # reopen this script as Administrator (click Yes on the popup)
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

Write-Host 'Installing OpenSSH Server (can take 1-3 minutes)...' -ForegroundColor Cyan
$cap = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*' | Select-Object -First 1
if ($cap.State -ne 'Installed') { Add-WindowsCapability -Online -Name $cap.Name | Out-Null }

Start-Service sshd
Set-Service -Name sshd -StartupType Automatic

# Allow SSH (22) and ping on all network profiles
if (-not (Get-NetFirewallRule -Name 'CyberOps-SSH-In' -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -Name 'CyberOps-SSH-In' -DisplayName 'CyberOps SSH (22) in' -Direction Inbound `
        -Protocol TCP -LocalPort 22 -Action Allow -Profile Any | Out-Null
}
if (-not (Get-NetFirewallRule -Name 'CyberOps-Ping-In' -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -Name 'CyberOps-Ping-In' -DisplayName 'CyberOps Ping in' -Direction Inbound `
        -Protocol ICMPv4 -IcmpType 8 -Action Allow -Profile Any | Out-Null
}

$ips = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' }).IPAddress

Write-Host "`nDone. Send these to Member 4:" -ForegroundColor Green
Write-Host "  IP address : $($ips -join ', ')"
Write-Host "  Username   : $env:USERNAME"
Write-Host "  Password   : your normal Windows password (NOT your PIN)"
Write-Host "`nAfter the probe runs, your defrag log will be at C:\LabAudit\defrag-log.txt"
Read-Host "`nPress Enter to close"
