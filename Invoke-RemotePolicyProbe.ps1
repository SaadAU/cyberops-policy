# Q4 - Route 2 Remote Policy Probe (Member 4)
# Target IP matrix -> port audit -> remote defrag -> RDP/firewall audit -> compliance report
# Run on any set-up Windows laptop (admin PowerShell):
#   irm https://raw.githubusercontent.com/USER/cyberops-policy/main/Invoke-RemotePolicyProbe.ps1 | iex

$Ports = @(80, 3389, 22, 8291)

# Target IP matrix - typed in each run, so it works on any network
$Targets = (Read-Host 'Enter target IPs, comma separated (e.g. 192.168.88.10,192.168.88.11)') -split '[,\s]+' | Where-Object { $_ }

function Test-Port($ip, $port) {
    $c = New-Object System.Net.Sockets.TcpClient
    try { $c.ConnectAsync($ip, $port).Wait(1000) -and $c.Connected } catch { $false } finally { $c.Close() }
}

$cred = Get-Credential -UserName 'probe' -Message 'Login for the target laptops (probe / Lab@12345)'

$report = foreach ($ip in $Targets) {
    Write-Host "`n=== $ip ===" -ForegroundColor Cyan

    # 1. Port audit
    $portList = foreach ($p in $Ports) { "${p}:" + $(if (Test-Port $ip $p) { 'open' } else { 'closed' }) }
    Write-Host "  Ports: $($portList -join '  ')"

    # 2. Remote defrag + RDP/firewall audit
    $info = $null
    try {
        $info = Invoke-Command -ComputerName $ip -Credential $cred -ErrorAction Stop -ScriptBlock {
            New-Item C:\LabAudit -ItemType Directory -Force | Out-Null
            $d = defrag C: /U /V | Out-String
            $d | Set-Content C:\LabAudit\defrag-log.txt
            $os = Get-CimInstance Win32_OperatingSystem
            [pscustomobject]@{
                Hostname    = $env:COMPUTERNAME
                OS          = "$($os.Caption) (build $($os.BuildNumber))"
                RDPEnabled  = ((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server').fDenyTSConnections -eq 0)
                RDPFirewall = (Get-NetFirewallRule -DisplayGroup 'Remote Desktop' | ForEach-Object { "$($_.DisplayName)=$($_.Enabled)" }) -join '; '
                Defrag      = $d.Trim()
            }
        }
        Write-Host "  $($info.Hostname) | $($info.OS) | RDP enabled: $($info.RDPEnabled) | defrag done" -ForegroundColor Green
    } catch {
        Write-Host "  No remote access (not Windows, or setup not run): $($_.Exception.Message)" -ForegroundColor Yellow
    }

    [pscustomobject]@{
        IP          = $ip
        Hostname    = $info.Hostname
        OS          = $info.OS
        Ports       = $portList -join ' '
        RDPEnabled  = $info.RDPEnabled
        RDPFirewall = $info.RDPFirewall
        Compliance  = $(if (-not $info) { 'NO REMOTE ACCESS' } elseif ($info.RDPEnabled) { 'REVIEW - RDP on' } else { 'PASS' })
        DefragLog   = $info.Defrag
    }
}

# 3. Compliance report
$json = Join-Path $HOME 'compliance-audit.json'
$txt  = Join-Path $HOME 'compliance-audit.txt'
$report | ConvertTo-Json | Set-Content $json
$report | Format-List | Out-File $txt -Width 300
$report | Format-Table IP, Hostname, Ports, RDPEnabled, Compliance -AutoSize
Write-Host "Saved: $json" -ForegroundColor Green
Write-Host "Saved: $txt" -ForegroundColor Green
notepad $txt
