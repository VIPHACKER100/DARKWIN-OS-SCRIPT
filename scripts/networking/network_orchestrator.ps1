#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN Network Orchestrator - Automated network configuration and anonymization
.DESCRIPTION
    Comprehensive network automation for VPN setup, proxy chains, traffic routing,
    and anonymization for penetration testing operations.
.PARAMETER Action
    Action to perform (SetupVPN, ConfigureProxy, EnableTOR, TestConnectivity, Cleanup)
.EXAMPLE
    .\network_orchestrator.ps1 -Action SetupVPN -VPNConfig "C:\DARKWIN\Config\vpn\lab.ovpn"
.EXAMPLE
    .\network_orchestrator.ps1 -Action ConfigureProxy -ProxyChain @("socks5://127.0.0.1:9050", "http://proxy.local:8080")
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("SetupVPN", "ConfigureProxy", "EnableTOR", "TestConnectivity", "Cleanup", "Status")]
    [string]$Action,
    
    [Parameter(Mandatory = $false)]
    [string]$VPNConfig = "",
    
    [Parameter(Mandatory = $false)]
    [string[]]$ProxyChain = @(),
    
    [Parameter(Mandatory = $false)]
    [string]$Interface = "Ethernet",
    
    [Parameter(Mandatory = $false)]
    [switch]$EnableKillSwitch
)

$ErrorActionPreference = "Continue"

$NetworkConfig = @{
    VPNPath           = "C:\Program Files\OpenVPN\bin\openvpn.exe"
    TORPath           = "C:\Program Files\Tor\tor.exe"
    ProxyChainsConfig = "C:\DARKWIN\Config\networking\proxychains.conf"
    LogPath           = "C:\DARKWIN\Logs\Networking\network_$(Get-Date -Format 'yyyyMMdd').log"
}

function Write-NetLog {
    param([string]$Message, [string]$Level = "INFO")
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logDir = Split-Path $NetworkConfig.LogPath -Parent
    
    if (-not (Test-Path $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }
    
    $color = switch ($Level) {
        "INFO" { "Cyan" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        "ERROR" { "Red" }
        "NETWORK" { "Magenta" }
    }
    
    $logMessage = "[$timestamp] [$Level] $Message"
    Write-Host $logMessage -ForegroundColor $color
    Add-Content -Path $NetworkConfig.LogPath -Value $logMessage
}

# Setup VPN connection
function Start-VPNConnection {
    param([string]$ConfigFile)
    
    Write-NetLog "Setting up VPN connection..." -Level INFO
    
    if (-not (Test-Path $ConfigFile)) {
        Write-NetLog "VPN config file not found: $ConfigFile" -Level ERROR
        return
    }
    
    if (-not (Test-Path $NetworkConfig.VPNPath)) {
        Write-NetLog "OpenVPN not installed. Installing..." -Level WARNING
        Install-OpenVPN
    }
    
    Write-NetLog "Starting OpenVPN with config: $ConfigFile" -Level INFO
    
    # Start OpenVPN in background
    $vpnProcess = Start-Process -FilePath $NetworkConfig.VPNPath `
        -ArgumentList "--config `"$ConfigFile`"" `
        -PassThru -NoNewWindow
    
    # Wait for connection
    Start-Sleep -Seconds 5
    
    # Verify connection
    $status = Test-VPNConnection
    
    if ($status) {
        Write-NetLog "VPN connected successfully" -Level SUCCESS
        
        if ($EnableKillSwitch) {
            Enable-NetworkKillSwitch
        }
    }
    else {
        Write-NetLog "VPN connection failed" -Level ERROR
    }
}

# Test VPN connection
function Test-VPNConnection {
    Write-NetLog "Testing VPN connection..." -Level INFO
    
    # Check for TAP adapter
    $tapAdapter = Get-NetAdapter | Where-Object { $_.InterfaceDescription -like "*TAP-Windows*" -and $_.Status -eq "Up" }
    
    if ($tapAdapter) {
        Write-NetLog "VPN adapter active: $($tapAdapter.Name)" -Level SUCCESS
        
        # Test external IP
        try {
            $externalIP = (Invoke-RestMethod -Uri "https://api.ipify.org?format=json").ip
            Write-NetLog "External IP: $externalIP" -Level INFO
            return $true
        }
        catch {
            Write-NetLog "Failed to get external IP" -Level WARNING
            return $false
        }
    }
    else {
        Write-NetLog "No active VPN adapter found" -Level ERROR
        return $false
    }
}

# Install OpenVPN
function Install-OpenVPN {
    Write-NetLog "Installing OpenVPN..." -Level INFO
    
    $installerUrl = "https://swupdate.openvpn.org/community/releases/OpenVPN-2.6.8-I001-amd64.msi"
    $installerPath = "$env:TEMP\openvpn-installer.msi"
    
    try {
        Invoke-WebRequest -Uri $installerUrl -OutFile $installerPath -UseBasicParsing
        Start-Process -FilePath "msiexec.exe" -ArgumentList "/i `"$installerPath`" /qn" -Wait
        Write-NetLog "OpenVPN installed successfully" -Level SUCCESS
    }
    catch {
        Write-NetLog "OpenVPN installation failed: $($_.Exception.Message)" -Level ERROR
    }
}

# Enable network kill switch (firewall rules)
function Enable-NetworkKillSwitch {
    Write-NetLog "Enabling network kill switch..." -Level WARNING
    
    # Block all non-VPN traffic
    New-NetFirewallRule -DisplayName "DARKWIN_KillSwitch_BlockAll" `
        -Direction Outbound `
        -Action Block `
        -Enabled True `
        -Profile Any
    
    # Allow VPN traffic
    New-NetFirewallRule -DisplayName "DARKWIN_KillSwitch_AllowVPN" `
        -Direction Outbound `
        -Action Allow `
        -InterfaceType Lan `
        -Profile Any
    
    Write-NetLog "Kill switch enabled - All non-VPN traffic blocked" -Level SUCCESS
}

# Configure proxy chain
function Set-ProxyChain {
    param([string[]]$Proxies)
    
    Write-NetLog "Configuring proxy chain with $($Proxies.Count) proxies..." -Level INFO
    
    $proxyConfig = @"
# DARKWIN Proxy Chain Configuration
# Generated: $(Get-Date)

strict_chain
proxy_dns
remote_dns_subnet 224
tcp_read_time_out 15000
tcp_connect_time_out 8000

[ProxyList]
"@
    
    foreach ($proxy in $Proxies) {
        Write-NetLog "Adding proxy: $proxy" -Level INFO
        
        if ($proxy -match "^(socks5|socks4|http)://([^:]+):(\d+)$") {
            $type = $matches[1]
            $host = $matches[2]
            $port = $matches[3]
            
            $proxyConfig += "`n$type $host $port"
        }
        else {
            Write-NetLog "Invalid proxy format: $proxy" -Level WARNING
        }
    }
    
    $configDir = Split-Path $NetworkConfig.ProxyChainsConfig -Parent
    if (-not (Test-Path $configDir)) {
        New-Item -ItemType Directory -Path $configDir -Force | Out-Null
    }
    
    Set-Content -Path $NetworkConfig.ProxyChainsConfig -Value $proxyConfig -Force
    Write-NetLog "Proxy chain configuration saved" -Level SUCCESS
    
    # Set system proxy
    Set-SystemProxy -ProxyServer "$($Proxies[0])"
}

# Set system proxy
function Set-SystemProxy {
    param([string]$ProxyServer)
    
    Write-NetLog "Setting system proxy: $ProxyServer" -Level INFO
    
    # Parse proxy URL
    if ($ProxyServer -match "^https?://([^:]+):(\d+)$") {
        $proxyHost = $matches[1]
        $proxyPort = $matches[2]
        
        # Set registry keys
        Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" `
            -Name ProxyEnable -Value 1
        Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" `
            -Name ProxyServer -Value "$proxyHost:$proxyPort"
        
        Write-NetLog "System proxy configured" -Level SUCCESS
    }
}

# Enable TOR
function Start-TORService {
    Write-NetLog "Starting TOR service..." -Level INFO
    
    if (-not (Test-Path $NetworkConfig.TORPath)) {
        Write-NetLog "TOR not installed. Installing..." -Level WARNING
        Install-TOR
    }
    
    # Start TOR
    $torProcess = Start-Process -FilePath $NetworkConfig.TORPath `
        -ArgumentList "--SocksPort 9050" `
        -PassThru -NoNewWindow -WindowStyle Hidden
    
    # Wait for TOR to start
    Start-Sleep -Seconds 10
    
    # Configure system to use TOR
    Set-SystemProxy -ProxyServer "socks5://127.0.0.1:9050"
    
    # Test TOR connection
    try {
        $torIP = (Invoke-RestMethod -Uri "https://check.torproject.org/api/ip" -Proxy "socks5://127.0.0.1:9050").IP
        Write-NetLog "TOR connected - IP: $torIP" -Level SUCCESS
    }
    catch {
        Write-NetLog "TOR connection test failed" -Level WARNING
    }
}

# Install TOR
function Install-TOR {
    Write-NetLog "Installing TOR Browser..." -Level INFO
    
    $torUrl = "https://www.torproject.org/dist/torbrowser/13.0/tor-expert-bundle-windows-x86_64-13.0.zip"
    $torZip = "$env:TEMP\tor-expert-bundle.zip"
    $torDir = "C:\Program Files\Tor"
    
    try {
        Invoke-WebRequest -Uri $torUrl -OutFile $torZip -UseBasicParsing
        Expand-Archive -Path $torZip -DestinationPath $torDir -Force
        Write-NetLog "TOR installed successfully" -Level SUCCESS
    }
    catch {
        Write-NetLog "TOR installation failed: $($_.Exception.Message)" -Level ERROR
    }
}

# Test network connectivity
function Test-NetworkConnectivity {
    Write-NetLog "Testing network connectivity..." -Level INFO
    
    $tests = @(
        @{Name = "Google DNS"; Host = "8.8.8.8"; Port = 53 },
        @{Name = "Cloudflare DNS"; Host = "1.1.1.1"; Port = 53 },
        @{Name = "HTTPS"; Host = "www.google.com"; Port = 443 }
    )
    
    foreach ($test in $tests) {
        try {
            $tcpClient = New-Object System.Net.Sockets.TcpClient
            $tcpClient.ConnectAsync($test.Host, $test.Port).Wait(3000) | Out-Null
            
            if ($tcpClient.Connected) {
                Write-NetLog "$($test.Name): Connected" -Level SUCCESS
                $tcpClient.Close()
            }
            else {
                Write-NetLog "$($test.Name): Failed" -Level ERROR
            }
        }
        catch {
            Write-NetLog "$($test.Name): Failed - $($_.Exception.Message)" -Level ERROR
        }
    }
    
    # Check external IP
    try {
        $externalIP = (Invoke-RestMethod -Uri "https://api.ipify.org?format=json" -TimeoutSec 5).ip
        Write-NetLog "External IP: $externalIP" -Level INFO
    }
    catch {
        Write-NetLog "Failed to retrieve external IP" -Level WARNING
    }
}

# Cleanup network configuration
function Clear-NetworkConfig {
    Write-NetLog "Cleaning up network configuration..." -Level WARNING
    
    # Disable system proxy
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" `
        -Name ProxyEnable -Value 0
    
    # Remove firewall rules
    Remove-NetFirewallRule -DisplayName "DARKWIN_KillSwitch_*" -ErrorAction SilentlyContinue
    
    # Stop VPN
    Get-Process | Where-Object { $_.ProcessName -eq "openvpn" } | Stop-Process -Force
    
    # Stop TOR
    Get-Process | Where-Object { $_.ProcessName -eq "tor" } | Stop-Process -Force
    
    Write-NetLog "Network configuration cleaned" -Level SUCCESS
}

# Get network status
function Get-NetworkStatus {
    Write-NetLog "Network Status Report" -Level INFO
    Write-Host "`nNetwork Adapters:" -ForegroundColor Cyan
    Get-NetAdapter | Where-Object { $_.Status -eq "Up" } | Format-Table Name, InterfaceDescription, Status, LinkSpeed
    
    Write-Host "`nActive Connections:" -ForegroundColor Cyan
    Get-NetTCPConnection | Where-Object { $_.State -eq "Established" } | 
    Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort, State | 
    Format-Table
    
    Write-Host "`nProxy Settings:" -ForegroundColor Cyan
    $proxyEnabled = Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -Name ProxyEnable
    $proxyServer = Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -Name ProxyServer -ErrorAction SilentlyContinue
    
    Write-Host "Proxy Enabled: $($proxyEnabled.ProxyEnable)" -ForegroundColor $(if ($proxyEnabled.ProxyEnable) { "Green" } else { "Yellow" })
    if ($proxyServer) {
        Write-Host "Proxy Server: $($proxyServer.ProxyServer)" -ForegroundColor Green
    }
}

# Main execution
Write-NetLog "========================================" -Level INFO
Write-NetLog "DARKWIN Network Orchestrator" -Level NETWORK
Write-NetLog "Action: $Action" -Level INFO
Write-NetLog "========================================" -Level INFO

switch ($Action) {
    "SetupVPN" {
        if (-not $VPNConfig) {
            Write-NetLog "VPN configuration file required (-VPNConfig parameter)" -Level ERROR
        }
        else {
            Start-VPNConnection -ConfigFile $VPNConfig
        }
    }
    
    "ConfigureProxy" {
        if ($ProxyChain.Count -eq 0) {
            Write-NetLog "Proxy chain required (-ProxyChain parameter)" -Level ERROR
        }
        else {
            Set-ProxyChain -Proxies $ProxyChain
        }
    }
    
    "EnableTOR" {
        Start-TORService
    }
    
    "TestConnectivity" {
        Test-NetworkConnectivity
    }
    
    "Cleanup" {
        Clear-NetworkConfig
    }
    
    "Status" {
        Get-NetworkStatus
    }
}

Write-NetLog "========================================" -Level SUCCESS
Write-NetLog "Network operation completed" -Level SUCCESS
Write-NetLog "========================================" -Level SUCCESS
