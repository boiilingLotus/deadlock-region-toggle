#Requires -Version 5.1
<#
    Deadlock region toggle for Windows 10/11.

    na / sa / off / on / status / list / block / unblock / allow / reset

    Uses Windows Defender Firewall and Valve's public SDR relay list.
    Not affiliated with Valve. Use at your own risk.
#>
param(
    [Parameter(Position = 0)]
    [ValidateSet('na', 'sa', 'off', 'on', 'status', 'list', 'block', 'unblock', 'allow', 'reset')]
    [string]$Command = 'status',
    [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
    [string[]]$Selectors = @()
)

$ErrorActionPreference = 'Stop'
$FeedUrl = 'https://api.steampowered.com/ISteamApps/GetSDRConfig/v1/?appid=1422450'
$Group = 'TL-Deadlock'
$StateDir = Join-Path $env:LOCALAPPDATA 'tl-deadlock'
$StateFile = Join-Path $StateDir 'mode.txt'
$PopsFile = Join-Path $StateDir 'pops.txt'
$NaPops = @('eze', 'gru', 'lim', 'scl', 'msp1')
$SaPops = @('gru')

# Same PoP -> region classification used by regionlock (v1.0.2).
$RegionMap = @{
    af    = @('jnb')
    apac  = @('bom2', 'ctu', 'ctum', 'ctut', 'ctuu', 'gum', 'hkg', 'hkg4', 'maa2', 'mhk1', 'msg1', 'msy1', 'mtp1', 'mty1', 'pek', 'pekm', 'pekt', 'peku', 'pvg', 'pvgm', 'pvgt', 'pvgu', 'seo', 'sgp', 'syd', 'tgd', 'tgdm', 'tgdt', 'tgdu', 'tyo')
    asia  = @('ctu', 'ctum', 'ctut', 'ctuu', 'hkg', 'hkg4', 'mhk1', 'msg1', 'mtp1', 'mty1', 'pek', 'pekm', 'pekt', 'peku', 'pvg', 'pvgm', 'pvgt', 'pvgu', 'seo', 'sgp', 'tgd', 'tgdm', 'tgdt', 'tgdu', 'tyo')
    eu    = @('ams', 'ams4', 'fra', 'fsn', 'hel', 'lhr', 'mad', 'mam1', 'mfr1', 'mln1', 'mlx1', 'mst1', 'par', 'sto', 'sto2', 'vie', 'waw')
    eue   = @('hel', 'sto', 'sto2', 'vie', 'waw')
    euw   = @('ams', 'ams4', 'fra', 'fsn', 'lhr', 'mad', 'mam1', 'mfr1', 'mln1', 'mlx1', 'mst1', 'par')
    india = @('bom2', 'maa2')
    jp    = @('mty1', 'tyo')
    kr    = @('seo')
    me    = @('dxb', 'mdb1')
    na    = @('atl', 'dfw', 'dfwm', 'eat', 'iad', 'lax', 'mas1', 'mat1', 'mch1', 'mdc1', 'mdf1', 'mla1', 'mmi1', 'mmo1', 'mny1', 'mpx1', 'msa1', 'msj1', 'msl1', 'mto1', 'ord', 'sea')
    nae   = @('atl', 'dfw', 'dfwm', 'iad', 'mas1', 'mat1', 'mch1', 'mdc1', 'mdf1', 'mmi1', 'mmo1', 'mny1', 'msl1', 'mto1', 'ord')
    naw   = @('eat', 'lax', 'mla1', 'mpx1', 'msa1', 'msj1', 'sea')
    oce   = @('gum', 'msy1', 'syd')
    sa    = @('eze', 'gru', 'lim', 'msp1', 'scl')
}

function Test-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Relaunch with a UAC prompt when a change is requested without admin rights.
if ($Command -notin @('status', 'list') -and -not (Test-Admin)) {
    $powershell = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $quotedScript = '"{0}"' -f $PSCommandPath
    $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $quotedScript, ("'{0}'" -f $Command))
    foreach ($selector in $Selectors) {
        $arguments += ("'{0}'" -f $selector)
    }
    Start-Process -FilePath $powershell -Verb RunAs -Wait -ArgumentList $arguments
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

function Expand-Selectors {
    param([object]$Feed, [string[]]$Items)
    $known = @($Feed.pops.PSObject.Properties.Name)
    $out = @()
    foreach ($item in $Items) {
        $key = $item.ToLowerInvariant()
        if ($RegionMap.ContainsKey($key)) {
            foreach ($pop in $RegionMap[$key]) {
                if ($known -contains $pop -and $out -notcontains $pop) { $out += $pop }
            }
        } elseif ($known -contains $key) {
            if ($out -notcontains $key) { $out += $key }
        } else {
            Write-Error ('Unknown POP or region selector: {0}' -f $item)
        }
    }
    return $out
}

function Remove-Rules {
    $existing = Get-NetFirewallRule -Group $Group -ErrorAction SilentlyContinue
    if ($existing) {
        $existing | Remove-NetFirewallRule -ErrorAction Stop
    }
}

function Get-BlockedPops {
    if (Test-Path $PopsFile) {
        $raw = (Get-Content $PopsFile -Raw).Trim()
        if ($raw) { return @($raw -split ',' | Where-Object { $_ }) }
    }
    return @()
}

function Clear-State {
    Remove-Rules
    if (Test-Path $StateFile) { Remove-Item $StateFile -Force }
    if (Test-Path $PopsFile) { Remove-Item $PopsFile -Force }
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
    Set-Content -Path $PopsFile -Value ($Pops -join ',') -Encoding ASCII
    Write-Host ('Mode {0}: blocked {1} IPs ({2}).' -f $Mode, $ips.Count, ($Pops -join ', '))
}

switch ($Command) {
    'na' {
        Set-Mode -Mode 'na' -Pops $NaPops
    }
    'sa' {
        Set-Mode -Mode 'sa' -Pops $SaPops
    }
    'off' {
        Clear-State
        Write-Host 'Off: rules removed.'
    }
    'on' {
        Set-Mode -Mode 'na' -Pops $NaPops
    }
    'list' {
        $feed = Get-Feed
        $regionOf = @{}
        foreach ($alias in $RegionMap.Keys) {
            foreach ($pop in $RegionMap[$alias]) {
                $regionOf[$pop] = @($regionOf[$pop]) + $alias
            }
        }
        foreach ($prop in ($feed.pops.PSObject.Properties | Sort-Object Name)) {
            $regions = if ($regionOf.ContainsKey($prop.Name)) { $regionOf[$prop.Name] -join ',' } else { '-' }
            Write-Host ('{0,-6} {1,-38} [{2}]' -f $prop.Name, $prop.Value.desc, $regions)
        }
    }
    'block' {
        if ($Selectors.Count -eq 0) { Write-Error 'Usage: tl.ps1 block <pop|region> ...' }
        $feed = Get-Feed
        $current = Get-BlockedPops
        $add = Expand-Selectors $feed $Selectors
        $union = @($current + $add | Select-Object -Unique)
        Set-Mode -Mode 'custom' -Pops $union
    }
    'unblock' {
        if ($Selectors.Count -eq 0) { Write-Error 'Usage: tl.ps1 unblock <pop|region> ...' }
        $feed = Get-Feed
        $remove = Expand-Selectors $feed $Selectors
        $keep = @(Get-BlockedPops | Where-Object { $remove -notcontains $_ })
        if ($keep.Count -eq 0) { Clear-State; Write-Host 'All rules removed.' }
        else { Set-Mode -Mode 'custom' -Pops $keep }
    }
    'allow' {
        if ($Selectors.Count -eq 0) { Write-Error 'Usage: tl.ps1 allow <pop|region> ...' }
        $feed = Get-Feed
        $keep = Expand-Selectors $feed $Selectors
        $block = @($feed.pops.PSObject.Properties.Name | Where-Object { $keep -notcontains $_ })
        Set-Mode -Mode 'custom' -Pops $block
    }
    'reset' {
        Clear-State
        Write-Host 'All rules removed.'
    }
    'status' {
        $mode = if (Test-Path $StateFile) { (Get-Content $StateFile -Raw).Trim() } else { 'off' }
        $rules = @(Get-NetFirewallRule -Group $Group -ErrorAction SilentlyContinue | Where-Object Enabled)
        Write-Host ('Mode: {0}' -f $mode)
        Write-Host ('Active rules in group "{0}": {1}' -f $Group, $rules.Count)
        if ($rules.Count -eq 0) {
            Write-Host 'Off: no active rules.'
        }
    }
}
