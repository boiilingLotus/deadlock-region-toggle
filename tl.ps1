#Requires -Version 5.1
<#
    Deadlock region toggle for Windows 10/11.

    na      Block every Latin American relay (Buenos Aires, Sao Paulo, Lima, Santiago).
    sa      Block only Brazil (Sao Paulo); the rest of Latin America stays open.
    status  Show the last applied mode and how many rules are active.

    Uses Windows Defender Firewall and Valve's public SDR relay list.
    Not affiliated with Valve. Use at your own risk.
#>
param(
    [Parameter(Position = 0)]
    [ValidateSet('na', 'sa', 'status')]
    [string]$Command = 'status'
)

$ErrorActionPreference = 'Stop'
$FeedUrl = 'https://api.steampowered.com/ISteamApps/GetSDRConfig/v1/?appid=1422450'
$Group = 'TL-Deadlock'
$StateDir = Join-Path $env:LOCALAPPDATA 'tl-deadlock'
$StateFile = Join-Path $StateDir 'mode.txt'
$NaPops = @('eze', 'gru', 'lim', 'scl')
$SaPops = @('gru')

function Test-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Relaunch with a UAC prompt when a change is requested without admin rights.
if ($Command -ne 'status' -and -not (Test-Admin)) {
    $powershell = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $quotedScript = '"{0}"' -f $PSCommandPath
    $quotedCommand = "'{0}'" -f $Command
    Start-Process -FilePath $powershell -Verb RunAs -Wait -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $quotedScript, $quotedCommand
    )
    exit
}

function Get-Feed {
    try {
        return Invoke-RestMethod -Uri $FeedUrl -TimeoutSec 20 -ErrorAction Stop
    } catch {
        Write-Error ('Could not download Valve relay list: {0}' -f $_)
    }
}

function Get-Ips {
    param([object]$Feed, [string[]]$Pops)
    $ips = @()
    foreach ($pop in $Pops) {
        $property = $Feed.pops.PSObject.Properties[$pop]
        if ($null -eq $property) { continue }
        foreach ($relay in $property.Value.relays) {
            if ($relay.ipv4 -and $ips -notcontains $relay.ipv4) {
                $ips += $relay.ipv4
            }
        }
    }
    return $ips
}

function Remove-Rules {
    $existing = Get-NetFirewallRule -Group $Group -ErrorAction SilentlyContinue
    if ($existing) {
        $existing | Remove-NetFirewallRule -ErrorAction Stop
    }
}

function Set-Mode {
    param([string]$Mode, [string[]]$Pops)
    $feed = Get-Feed
    $ips = @(Get-Ips $feed $Pops)
    if ($ips.Count -eq 0) {
        Write-Error 'No relay IPs found for the requested mode.'
    }
    Remove-Rules
    foreach ($ip in $ips) {
        New-NetFirewallRule `
            -DisplayName ('TL-Deadlock {0} {1}' -f $Mode, $ip) `
            -Group $Group `
            -Direction Outbound `
            -Action Block `
            -Protocol UDP `
            -RemoteAddress $ip `
            -Profile Any `
            -Enabled True `
            -Description ('mode={0}; revision={1}' -f $Mode, $feed.revision) | Out-Null
    }
    if (-not (Test-Path $StateDir)) {
        New-Item -ItemType Directory -Path $StateDir -Force | Out-Null
    }
    Set-Content -Path $StateFile -Value $Mode -Encoding ASCII
    Write-Host ('Mode {0}: blocked {1} IPs ({2}).' -f $Mode, $ips.Count, ($Pops -join ', '))
}

switch ($Command) {
    'na' {
        Set-Mode -Mode 'na' -Pops $NaPops
    }
    'sa' {
        Set-Mode -Mode 'sa' -Pops $SaPops
    }
    'status' {
        $mode = if (Test-Path $StateFile) { (Get-Content $StateFile -Raw).Trim() } else { 'unknown' }
        $rules = @(Get-NetFirewallRule -Group $Group -ErrorAction SilentlyContinue | Where-Object Enabled)
        Write-Host ('Saved mode: {0}' -f $mode)
        Write-Host ('Active rules in group "{0}": {1}' -f $Group, $rules.Count)
        if ($rules.Count -eq 0) {
            Write-Warning 'No active rules. Run: .\\tl.ps1 na   or   .\\tl.ps1 sa'
        }
    }
}
