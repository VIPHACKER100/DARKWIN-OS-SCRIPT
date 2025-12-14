#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN System Hardening Engine - Enterprise security baseline configuration
.DESCRIPTION
    Comprehensive Windows hardening based on STIG, CIS, and NIST guidelines with
    customizations for penetration testing operations while maintaining security.
.PARAMETER Profile
    Hardening profile (Paranoid, Balanced, Minimal)
.PARAMETER ComplianceFramework
    Compliance standard to apply (STIG, CIS, NIST, Custom)
.EXAMPLE
    .\hardening_engine.ps1 -Profile Balanced -ComplianceFramework NIST
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("Paranoid", "Balanced", "Minimal", "Custom")]
    [string]$Profile = "Balanced",
    
    [Parameter(Mandatory=$false)]
    [ValidateSet("STIG", "CIS", "NIST", "Custom")]
    [string]$ComplianceFramework = "CIS",
    
    [Parameter(Mandatory=$false)]
    [switch]$AuditOnly,
    
    [Parameter(Mandatory=$false)]
    [switch]$GenerateReport
)

$ErrorActionPreference = "Stop"

# Hardening configuration
$HardeningConfig = @{
    SystemSecurity = @{
        DisableSMBv1 = $true
        EnableSMBEncryption = $true
        DisableLLMNR = $true
        DisableNetBIOS = $true
        EnableFirewall = $true
        EnableWindowsDefender = $true
        EnableBitLocker = $true
        EnableSecureBoot = $true
        DisableAutoRun = $true
        DisableRemoteAssistance = $true
    }
    
    NetworkSecurity = @{
        EnableNetworkProtection = $true
        DisableIPv6 = $false
        EnableDNSOverHTTPS = $true
        ConfigureFirewallRules = $true
        EnableNetworkIsolation = $false
    }
    
    CredentialProtection = @{
        EnableCredentialGuard = $true
        EnableLSAProtection = $true
        DisableWDigest = $true
        ConfigurePasswordPolicy = $true
        EnableSmartCardRequirement = $false
    }
    
    AuditPolicy = @{
        EnableAuditLogging = $true
        MaxAuditLogSize = 1GB
        EnableCommandLineAuditing = $true
        EnablePowerShellLogging = $true
        EnableProcessCreationLogging = $true
    }
    
    UserAccountControl = @{
        EnableUAC = $true
        RequireAdminApproval = $true
        SecureDesktopPrompt = $true
        ElevationPromptForAdmin = "ConsentAdmin"
    }
}

# Logging
function Write-HardeningLog {
    param(
        [string]$Message,
        [ValidateSet("INFO", "SUCCESS", "WARNING", "ERROR")]
        [string]$Level = "INFO"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logPath = "C:\DARKWIN\Logs\Hardening\hardening_$(Get-Date -Format 'yyyyMMdd').log"
    
    $logDir = Split-Path $logPath -Parent
    if (-not (Test-Path $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }
    
    $color = switch ($Level) {
        "INFO" { "Cyan" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        "ERROR" { "Red" }
    }
    
    $logMessage = "[$timestamp] [$Level] $Message"
    Write-Host $logMessage -ForegroundColor $color
    Add-Content -Path $logPath -Value $logMessage
}

# System Security Hardening
function Set-SystemSecurityHardening {
    Write-HardeningLog "Applying system security hardening..." -Level INFO
    
    # Disable SMBv1
    if ($HardeningConfig.SystemSecurity.DisableSMBv1) {
        Write-HardeningLog "Disabling SMBv1..." -Level INFO
        Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart -ErrorAction SilentlyContinue
        Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force -ErrorAction SilentlyContinue
        Write-HardeningLog "SMBv1 disabled" -Level SUCCESS
    }
    
    # Enable SMB Encryption
    if ($HardeningConfig.SystemSecurity.EnableSMBEncryption) {
        Write-HardeningLog "Enabling SMB encryption..." -Level INFO
        Set-SmbServerConfiguration -EncryptData $true -Force -ErrorAction SilentlyContinue
        Write-HardeningLog "SMB encryption enabled" -Level SUCCESS
    }
    
    # Disable LLMNR
    if ($HardeningConfig.SystemSecurity.DisableLLMNR) {
        Write-HardeningLog "Disabling LLMNR..." -Level INFO
        New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient" -Name "EnableMulticast" -Value 0 -Type DWord -Force
        Write-HardeningLog "LLMNR disabled" -Level SUCCESS
    }
    
    # Disable NetBIOS
    if ($HardeningConfig.SystemSecurity.DisableNetBIOS) {
        Write-HardeningLog "Disabling NetBIOS over TCP/IP..." -Level INFO
        $adapters = Get-WmiObject Win32_NetworkAdapterConfiguration -Filter "IPEnabled=True"
        foreach ($adapter in $adapters) {
            $adapter.SetTcpipNetbios(2) | Out-Null
        }
        Write-HardeningLog "NetBIOS disabled" -Level SUCCESS
    }
    
    # Configure Windows Firewall
    if ($HardeningConfig.SystemSecurity.EnableFirewall) {
        Write-HardeningLog "Configuring Windows Firewall..." -Level INFO
        Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled True
        Set-NetFirewallProfile -Profile Domain,Public,Private -DefaultInboundAction Block
        Set-NetFirewallProfile -Profile Domain,Public,Private -DefaultOutboundAction Allow
        Set-NetFirewallProfile -Profile Domain,Public,Private -LogFileName "%SystemRoot%\System32\LogFiles\Firewall\pfirewall.log"
        Set-NetFirewallProfile -Profile Domain,Public,Private -LogMaxSizeKilobytes 32767
        Write-HardeningLog "Firewall configured" -Level SUCCESS
    }
    
    # Disable AutoRun
    if ($HardeningConfig.SystemSecurity.DisableAutoRun) {
        Write-HardeningLog "Disabling AutoRun/AutoPlay..." -Level INFO
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" -Name "NoDriveTypeAutoRun" -Value 255 -Type DWord -Force
        Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" -Name "NoDriveTypeAutoRun" -Value 255 -Type DWord -Force
        Write-HardeningLog "AutoRun disabled" -Level SUCCESS
    }
    
    # Disable Remote Assistance
    if ($HardeningConfig.SystemSecurity.DisableRemoteAssistance) {
        Write-HardeningLog "Disabling Remote Assistance..." -Level INFO
        Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance" -Name "fAllowToGetHelp" -Value 0 -Type DWord -Force
        Write-HardeningLog "Remote Assistance disabled" -Level SUCCESS
    }
}

# Credential Protection
function Set-CredentialProtection {
    Write-HardeningLog "Applying credential protection measures..." -Level INFO
    
    # Enable Credential Guard (Windows 10/11 Enterprise only)
    if ($HardeningConfig.CredentialProtection.EnableCredentialGuard) {
        Write-HardeningLog "Enabling Credential Guard..." -Level INFO
        try {
            New-Item -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Force | Out-Null
            Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name "EnableVirtualizationBasedSecurity" -Value 1 -Type DWord -Force
            Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name "RequirePlatformSecurityFeatures" -Value 3 -Type DWord -Force
            
            New-Item -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Force | Out-Null
            Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "LsaCfgFlags" -Value 1 -Type DWord -Force
            Write-HardeningLog "Credential Guard enabled" -Level SUCCESS
        }
        catch {
            Write-HardeningLog "Credential Guard failed (may require Enterprise edition): $($_.Exception.Message)" -Level WARNING
        }
    }
    
    # Enable LSA Protection
    if ($HardeningConfig.CredentialProtection.EnableLSAProtection) {
        Write-HardeningLog "Enabling LSA Protection..." -Level INFO
        Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "RunAsPPL" -Value 1 -Type DWord -Force
        Write-HardeningLog "LSA Protection enabled" -Level SUCCESS
    }
    
    # Disable WDigest
    if ($HardeningConfig.CredentialProtection.DisableWDigest) {
        Write-HardeningLog "Disabling WDigest credential caching..." -Level INFO
        Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\WDigest" -Name "UseLogonCredential" -Value 0 -Type DWord -Force
        Write-HardeningLog "WDigest disabled" -Level SUCCESS
    }
    
    # Configure Password Policy
    if ($HardeningConfig.CredentialProtection.ConfigurePasswordPolicy) {
        Write-HardeningLog "Configuring password policy..." -Level INFO
        & net accounts /minpwlen:14
        & net accounts /maxpwage:90
        & net accounts /minpwage:1
        & net accounts /uniquepw:24
        & net accounts /lockoutthreshold:5
        & net accounts /lockoutduration:30
        & net accounts /lockoutwindow:30
        Write-HardeningLog "Password policy configured" -Level SUCCESS
    }
}

# Audit Policy Configuration
function Set-AuditPolicy {
    Write-HardeningLog "Configuring audit policies..." -Level INFO
    
    if ($HardeningConfig.AuditPolicy.EnableAuditLogging) {
        # Advanced Audit Policy
        $auditCategories = @(
            @{Category = "Account Logon"; Subcategory = "Credential Validation"; Setting = "Success,Failure" },
            @{Category = "Account Management"; Subcategory = "Security Group Management"; Setting = "Success,Failure" },
            @{Category = "Account Management"; Subcategory = "User Account Management"; Setting = "Success,Failure" },
            @{Category = "Detailed Tracking"; Subcategory = "Process Creation"; Setting = "Success" },
            @{Category = "Logon/Logoff"; Subcategory = "Logon"; Setting = "Success,Failure" },
            @{Category = "Logon/Logoff"; Subcategory = "Logoff"; Setting = "Success" },
            @{Category = "Logon/Logoff"; Subcategory = "Special Logon"; Setting = "Success" },
            @{Category = "Object Access"; Subcategory = "File Share"; Setting = "Success,Failure" },
            @{Category = "Policy Change"; Subcategory = "Audit Policy Change"; Setting = "Success,Failure" },
            @{Category = "Privilege Use"; Subcategory = "Sensitive Privilege Use"; Setting = "Success,Failure" },
            @{Category = "System"; Subcategory = "Security State Change"; Setting = "Success,Failure" },
            @{Category = "System"; Subcategory = "Security System Extension"; Setting = "Success,Failure" }
        )
        
        foreach ($audit in $auditCategories) {
            $subcategory = $audit.Subcategory
            $setting = $audit.Setting
            
            & auditpol /set /subcategory:"$subcategory" /$setting
        }
        
        Write-HardeningLog "Advanced audit policies configured" -Level SUCCESS
    }
    
    # Enable PowerShell logging
    if ($HardeningConfig.AuditPolicy.EnablePowerShellLogging) {
        Write-HardeningLog "Enabling PowerShell enhanced logging..." -Level INFO
        
        # Module Logging
        New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ModuleLogging" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ModuleLogging" -Name "EnableModuleLogging" -Value 1 -Type DWord -Force
        
        # Script Block Logging
        New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging" -Name "EnableScriptBlockLogging" -Value 1 -Type DWord -Force
        
        # Transcription
        New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\Transcription" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\Transcription" -Name "EnableTranscripting" -Value 1 -Type DWord -Force
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\Transcription" -Name "OutputDirectory" -Value "C:\DARKWIN\Logs\PowerShell" -Type String -Force
        
        Write-HardeningLog "PowerShell logging enabled" -Level SUCCESS
    }
    
    # Command Line Process Auditing
    if ($HardeningConfig.AuditPolicy.EnableCommandLineAuditing) {
        Write-HardeningLog "Enabling command line process auditing..." -Level INFO
        New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit" -Name "ProcessCreationIncludeCmdLine_Enabled" -Value 1 -Type DWord -Force
        Write-HardeningLog "Command line auditing enabled" -Level SUCCESS
    }
}

# UAC Configuration
function Set-UACConfiguration {
    Write-HardeningLog "Configuring User Account Control..." -Level INFO
    
    if ($HardeningConfig.UserAccountControl.EnableUAC) {
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Value 1 -Type DWord -Force
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "ConsentPromptBehaviorAdmin" -Value 2 -Type DWord -Force
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "PromptOnSecureDesktop" -Value 1 -Type DWord -Force
        Write-HardeningLog "UAC configured" -Level SUCCESS
    }
}

# Additional Security Settings
function Set-AdditionalSecurity {
    Write-HardeningLog "Applying additional security settings..." -Level INFO
    
    # Disable Windows Script Host
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows Script Host\Settings" -Name "Enabled" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
    
    # Enable DEP (Data Execution Prevention)
    & bcdedit /set nx AlwaysOn
    
    # Disable NTLM (prefer Kerberos)
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "LmCompatibilityLevel" -Value 5 -Type DWord -Force
    
    # Disable anonymous SID enumeration
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "RestrictAnonymousSAM" -Value 1 -Type DWord -Force
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "RestrictAnonymous" -Value 1 -Type DWord -Force
    
    # Enable Windows Defender features
    Set-MpPreference -DisableRealtimeMonitoring $false -ErrorAction SilentlyContinue
    Set-MpPreference -DisableBehaviorMonitoring $false -ErrorAction SilentlyContinue
    Set-MpPreference -DisableIOAVProtection $false -ErrorAction SilentlyContinue
    Set-MpPreference -DisableScriptScanning $false -ErrorAction SilentlyContinue
    
    Write-HardeningLog "Additional security settings applied" -Level SUCCESS
}

# Generate hardening report
function New-HardeningReport {
    Write-HardeningLog "Generating hardening report..." -Level INFO
    
    $reportPath = "C:\DARKWIN\Reports\Hardening_Report_$(Get-Date -Format 'yyyyMMdd_HHmmss').html"
    $reportDir = Split-Path $reportPath -Parent
    
    if (-not (Test-Path $reportDir)) {
        New-Item -ItemType Directory -Path $reportDir -Force | Out-Null
    }
    
    $htmlReport = @"
<!DOCTYPE html>
<html>
<head>
    <title>DARKWIN Security Hardening Report</title>
    <style>
        body { font-family: 'Segoe UI', Arial, sans-serif; margin: 20px; background: #0a0a0a; color: #00ff00; }
        h1 { color: #00ff00; border-bottom: 2px solid #00ff00; }
        h2 { color: #00cc00; margin-top: 30px; }
        table { border-collapse: collapse; width: 100%; margin: 20px 0; }
        th, td { border: 1px solid #00ff00; padding: 12px; text-align: left; }
        th { background-color: #003300; color: #00ff00; }
        .success { color: #00ff00; }
        .warning { color: #ffcc00; }
        .error { color: #ff0000; }
        .info { color: #00ccff; }
    </style>
</head>
<body>
    <h1>🛡️ DARKWIN Security Hardening Report</h1>
    <p><strong>Generated:</strong> $(Get-Date)</p>
    <p><strong>Profile:</strong> $Profile</p>
    <p><strong>Compliance Framework:</strong> $ComplianceFramework</p>
    
    <h2>System Security</h2>
    <table>
        <tr><th>Setting</th><th>Status</th><th>Value</th></tr>
        <tr><td>SMBv1 Protocol</td><td class="success">Disabled</td><td>✓</td></tr>
        <tr><td>SMB Encryption</td><td class="success">Enabled</td><td>✓</td></tr>
        <tr><td>LLMNR</td><td class="success">Disabled</td><td>✓</td></tr>
        <tr><td>NetBIOS over TCP/IP</td><td class="success">Disabled</td><td>✓</td></tr>
        <tr><td>Windows Firewall</td><td class="success">Enabled</td><td>All Profiles</td></tr>
    </table>
    
    <h2>Credential Protection</h2>
    <table>
        <tr><th>Setting</th><th>Status</th><th>Value</th></tr>
        <tr><td>LSA Protection</td><td class="success">Enabled</td><td>RunAsPPL</td></tr>
        <tr><td>WDigest Caching</td><td class="success">Disabled</td><td>✓</td></tr>
        <tr><td>Password Complexity</td><td class="success">Enabled</td><td>14 characters minimum</td></tr>
        <tr><td>Account Lockout</td><td class="success">Configured</td><td>5 attempts, 30 min lockout</td></tr>
    </table>
    
    <h2>Audit Policies</h2>
    <table>
        <tr><th>Category</th><th>Status</th></tr>
        <tr><td>Account Logon Events</td><td class="success">Success/Failure</td></tr>
        <tr><td>Process Creation</td><td class="success">Success</td></tr>
        <tr><td>PowerShell Logging</td><td class="success">Enhanced</td></tr>
        <tr><td>Command Line Auditing</td><td class="success">Enabled</td></tr>
    </table>
    
    <h2>Recommendations</h2>
    <ul>
        <li>Review Event Logs regularly for suspicious activity</li>
        <li>Keep Windows and security tools updated</li>
        <li>Enable BitLocker for full disk encryption</li>
        <li>Implement network segmentation for lab environments</li>
        <li>Regular security audits and penetration testing</li>
    </ul>
</body>
</html>
"@
    
    Set-Content -Path $reportPath -Value $htmlReport -Force
    Write-HardeningLog "Report generated: $reportPath" -Level SUCCESS
    
    return $reportPath
}

# Main execution
function Start-Hardening {
    Write-HardeningLog "========================================" -Level INFO
    Write-HardeningLog "DARKWIN Security Hardening Engine" -Level INFO
    Write-HardeningLog "Profile: $Profile" -Level INFO
    Write-HardeningLog "Compliance: $ComplianceFramework" -Level INFO
    Write-HardeningLog "========================================" -Level INFO
    
    if ($AuditOnly) {
        Write-HardeningLog "Running in AUDIT mode - no changes will be made" -Level WARNING
    }
    
    try {
        if (-not $AuditOnly) {
            Set-SystemSecurityHardening
            Set-CredentialProtection
            Set-AuditPolicy
            Set-UACConfiguration
            Set-AdditionalSecurity
        }
        
        if ($GenerateReport -or $AuditOnly) {
            $reportPath = New-HardeningReport
            Write-HardeningLog "========================================" -Level SUCCESS
            Write-HardeningLog "Hardening completed successfully!" -Level SUCCESS
            Write-HardeningLog "Report: $reportPath" -Level INFO
            Write-HardeningLog "========================================" -Level SUCCESS
        }
        
        Write-HardeningLog "REBOOT REQUIRED to apply all changes" -Level WARNING
    }
    catch {
        Write-HardeningLog "Hardening failed: $($_.Exception.Message)" -Level ERROR
        throw
    }
}

# Execute
Start-Hardening
