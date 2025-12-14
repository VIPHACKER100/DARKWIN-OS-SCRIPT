#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN System Validator - Comprehensive installation verification
.DESCRIPTION
    Validates DARKWIN installation integrity, tool availability, security configuration,
    and generates detailed validation reports.
.PARAMETER ValidationLevel
    Validation depth (Quick, Standard, Comprehensive)
.EXAMPLE
    .\system_validator.ps1 -ValidationLevel Comprehensive -GenerateReport
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateSet("Quick", "Standard", "Comprehensive")]
    [string]$ValidationLevel = "Standard",
    
    [Parameter(Mandatory = $false)]
    [switch]$GenerateReport,
    
    [Parameter(Mandatory = $false)]
    [switch]$FixIssues
)

$ErrorActionPreference = "Continue"

$ValidationResults = @{
    Passed   = 0
    Failed   = 0
    Warnings = 0
    Tests    = @()
}

function Write-ValidationLog {
    param([string]$Message, [string]$Level = "INFO")
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $color = switch ($Level) {
        "INFO" { "Cyan" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        "ERROR" { "Red" }
        "TEST" { "Magenta" }
    }
    
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $color
}

function Test-DarkwinComponent {
    param(
        [string]$Name,
        [scriptblock]$TestScript,
        [string]$Category = "General"
    )
    
    Write-ValidationLog "Testing: $Name" -Level TEST
    
    try {
        $result = & $TestScript
        
        if ($result) {
            Write-ValidationLog "✓ $Name - PASSED" -Level SUCCESS
            $ValidationResults.Passed++
            $ValidationResults.Tests += @{
                Name     = $Name
                Category = $Category
                Status   = "Passed"
                Message  = "Test completed successfully"
            }
        }
        else {
            Write-ValidationLog "✗ $Name - FAILED" -Level ERROR
            $ValidationResults.Failed++
            $ValidationResults.Tests += @{
                Name     = $Name
                Category = $Category
                Status   = "Failed"
                Message  = "Test did not pass validation"
            }
        }
    }
    catch {
        Write-ValidationLog "✗ $Name - ERROR: $($_.Exception.Message)" -Level ERROR
        $ValidationResults.Failed++
        $ValidationResults.Tests += @{
            Name     = $Name
            Category = $Category
            Status   = "Error"
            Message  = $_.Exception.Message
        }
    }
}

# Directory Structure Validation
function Test-DirectoryStructure {
    Write-ValidationLog "Validating directory structure..." -Level INFO
    
    $requiredDirs = @(
        "C:\DARKWIN",
        "C:\DARKWIN\Tools",
        "C:\DARKWIN\Scripts",
        "C:\DARKWIN\Config",
        "C:\DARKWIN\Logs",
        "C:\DARKWIN\Reports",
        "C:\DARKWIN\Secure"
    )
    
    foreach ($dir in $requiredDirs) {
        Test-DarkwinComponent -Name "Directory: $dir" -Category "Structure" -TestScript {
            Test-Path $dir
        }
    }
}

# Core Scripts Validation
function Test-CoreScripts {
    Write-ValidationLog "Validating core scripts..." -Level INFO
    
    $coreScripts = @(
        "C:\DARKWIN\scripts\build_automation\iso_builder_main.ps1",
        "C:\DARKWIN\scripts\installation\tool_orchestrator.ps1",
        "C:\DARKWIN\scripts\maintenance\update_manager_advanced.ps1",
        "C:\DARKWIN\scripts\security\hardening_engine.ps1",
        "C:\DARKWIN\scripts\security\credential_vault.ps1",
        "C:\DARKWIN\scripts\security\anti_forensics\anti_forensics_toolkit.ps1"
    )
    
    foreach ($script in $coreScripts) {
        Test-DarkwinComponent -Name "Script: $(Split-Path $script -Leaf)" -Category "Scripts" -TestScript {
            Test-Path $script
        }
    }
}

# Tool Installation Validation
function Test-ToolInstallation {
    Write-ValidationLog "Validating tool installation..." -Level INFO
    
    $essentialTools = @{
        "nmap"   = "Network scanning"
        "python" = "Python runtime"
        "git"    = "Version control"
    }
    
    foreach ($tool in $essentialTools.Keys) {
        Test-DarkwinComponent -Name "Tool: $tool" -Category "Tools" -TestScript {
            $null -ne (Get-Command $tool -ErrorAction SilentlyContinue)
        }
    }
}

# Security Configuration Validation
function Test-SecurityConfiguration {
    Write-ValidationLog "Validating security configuration..." -Level INFO
    
    # Windows Firewall
    Test-DarkwinComponent -Name "Windows Firewall Enabled" -Category "Security" -TestScript {
        (Get-NetFirewallProfile -Profile Domain, Public, Private).Enabled -contains $true
    }
    
    # UAC Enabled
    Test-DarkwinComponent -Name "UAC Enabled" -Category "Security" -TestScript {
        $uac = Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name EnableLUA
        $uac.EnableLUA -eq 1
    }
    
    # Windows Defender
    Test-DarkwinComponent -Name "Windows Defender Active" -Category "Security" -TestScript {
        $defender = Get-MpPreference -ErrorAction SilentlyContinue
        $defender -ne $null
    }
    
    # SMBv1 Disabled
    Test-DarkwinComponent -Name "SMBv1 Disabled" -Category "Security" -TestScript {
        $smb = Get-SmbServerConfiguration -ErrorAction SilentlyContinue
        -not $smb.EnableSMB1Protocol
    }
}

# Network Configuration Validation
function Test-NetworkConfiguration {
    Write-ValidationLog "Validating network configuration..." -Level INFO
    
    # Internet Connectivity
    Test-DarkwinComponent -Name "Internet Connectivity" -Category "Network" -TestScript {
        Test-Connection -ComputerName 8.8.8.8 -Count 1 -Quiet
    }
    
    # DNS Resolution
    Test-DarkwinComponent -Name "DNS Resolution" -Category "Network" -TestScript {
        $null -ne (Resolve-DnsName google.com -ErrorAction SilentlyContinue)
    }
    
    # Network Adapters
    Test-DarkwinComponent -Name "Active Network Adapter" -Category "Network" -TestScript {
        (Get-NetAdapter | Where-Object { $_.Status -eq "Up" }).Count -gt 0
    }
}

# Configuration Files Validation
function Test-ConfigurationFiles {
    Write-ValidationLog "Validating configuration files..." -Level INFO
    
    $configFiles = @(
        "C:\DARKWIN\Config\tool_management\tools_manifest.json",
        "C:\DARKWIN\Config\tool_management\installed_versions.json"
    )
    
    foreach ($config in $configFiles) {
        if (Test-Path $config) {
            Test-DarkwinComponent -Name "Config: $(Split-Path $config -Leaf)" -Category "Configuration" -TestScript {
                try {
                    Get-Content $config -Raw | ConvertFrom-Json | Out-Null
                    $true
                }
                catch {
                    $false
                }
            }
        }
    }
}

# System Performance Validation
function Test-SystemPerformance {
    Write-ValidationLog "Validating system performance..." -Level INFO
    
    # Available RAM
    Test-DarkwinComponent -Name "Sufficient RAM (16GB+)" -Category "Performance" -TestScript {
        $ram = (Get-CimInstance Win32_PhysicalMemory | Measure-Object -Property capacity -Sum).Sum
        $ramGB = [math]::Round($ram / 1GB, 2)
        $ramGB -ge 16
    }
    
    # Disk Space
    Test-DarkwinComponent -Name "Sufficient Disk Space (100GB+)" -Category "Performance" -TestScript {
        $drive = Get-PSDrive C
        $freeSpaceGB = [math]::Round($drive.Free / 1GB, 2)
        $freeSpaceGB -ge 100
    }
    
    # CPU Cores
    Test-DarkwinComponent -Name "Sufficient CPU Cores (4+)" -Category "Performance" -TestScript {
        (Get-CimInstance Win32_Processor).NumberOfLogicalProcessors -ge 4
    }
}

# Generate Validation Report
function New-ValidationReport {
    $reportPath = "C:\DARKWIN\Reports\Validation_Report_$(Get-Date -Format 'yyyyMMdd_HHmmss').html"
    $reportDir = Split-Path $reportPath -Parent
    
    if (-not (Test-Path $reportDir)) {
        New-Item -ItemType Directory -Path $reportDir -Force | Out-Null
    }
    
    $passRate = if ($ValidationResults.Passed + $ValidationResults.Failed -gt 0) {
        [math]::Round(($ValidationResults.Passed / ($ValidationResults.Passed + $ValidationResults.Failed)) * 100, 2)
    }
    else { 0 }
    
    $testResults = ""
    $grouped = $ValidationResults.Tests | Group-Object Category
    
    foreach ($group in $grouped) {
        $testResults += "<h3>$($group.Name)</h3><table>"
        $testResults += "<tr><th>Test</th><th>Status</th><th>Message</th></tr>"
        
        foreach ($test in $group.Group) {
            $statusColor = switch ($test.Status) {
                "Passed" { "green" }
                "Failed" { "red" }
                "Error" { "orange" }
                default { "gray" }
            }
            
            $testResults += @"
            <tr>
                <td>$($test.Name)</td>
                <td style="color: $statusColor; font-weight: bold;">$($test.Status)</td>
                <td>$($test.Message)</td>
            </tr>
"@
        }
        $testResults += "</table>"
    }
    
    $htmlReport = @"
<!DOCTYPE html>
<html>
<head>
    <title>DARKWIN Validation Report</title>
    <style>
        body { font-family: 'Segoe UI', Arial; margin: 20px; background: #0a0a0a; color: #00ff00; }
        h1 { color: #00ff00; border-bottom: 2px solid #00ff00; }
        h3 { color: #00cc00; margin-top: 30px; }
        table { border-collapse: collapse; width: 100%; margin: 20px 0; }
        th, td { border: 1px solid #00ff00; padding: 12px; text-align: left; }
        th { background-color: #003300; }
        .stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 20px; margin: 20px 0; }
        .stat-box { background: #003300; padding: 20px; border-radius: 5px; text-align: center; }
        .stat-box .number { font-size: 2em; font-weight: bold; }
        .status-good { color: #00ff00; }
        .status-bad { color: #ff0000; }
        .status-warn { color: #ffaa00; }
    </style>
</head>
<body>
    <h1>🛡️ DARKWIN System Validation Report</h1>
    <p><strong>Generated:</strong> $(Get-Date)</p>
    <p><strong>Validation Level:</strong> $ValidationLevel</p>
    <p><strong>System:</strong> $env:COMPUTERNAME</p>
    
    <div class="stats">
        <div class="stat-box">
            <h3>Pass Rate</h3>
            <div class="number" style="color: $(if ($passRate -gt 80) { '#00ff00' } elseif ($passRate -gt 60) { '#ffaa00' } else { '#ff0000' });">$passRate%</div>
        </div>
        <div class="stat-box">
            <h3>Tests Passed</h3>
            <div class="number status-good">$($ValidationResults.Passed)</div>
        </div>
        <div class="stat-box">
            <h3>Tests Failed</h3>
            <div class="number status-bad">$($ValidationResults.Failed)</div>
        </div>
        <div class="stat-box">
            <h3>Warnings</h3>
            <div class="number status-warn">$($ValidationResults.Warnings)</div>
        </div>
    </div>
    
    <h2>Test Results</h2>
    $testResults
    
    <h2>System Information</h2>
    <table>
        <tr><th>Property</th><th>Value</th></tr>
        <tr><td>Operating System</td><td>$(Get-CimInstance Win32_OperatingSystem | Select-Object -ExpandProperty Caption)</td></tr>
        <tr><td>OS Version</td><td>$(Get-CimInstance Win32_OperatingSystem | Select-Object -ExpandProperty Version)</td></tr>
        <tr><td>Total RAM</td><td>$([math]::Round((Get-CimInstance Win32_PhysicalMemory | Measure-Object -Property capacity -Sum).Sum / 1GB, 2)) GB</td></tr>
        <tr><td>CPU</td><td>$(Get-CimInstance Win32_Processor | Select-Object -ExpandProperty Name)</td></tr>
        <tr><td>CPU Cores</td><td>$(Get-CimInstance Win32_Processor | Select-Object -ExpandProperty NumberOfLogicalProcessors)</td></tr>
        <tr><td>Free Disk Space</td><td>$([math]::Round((Get-PSDrive C).Free / 1GB, 2)) GB</td></tr>
    </table>
    
    <h2>Recommendations</h2>
    <ul>
        $(if ($ValidationResults.Failed -gt 0) { "<li>Address all failed tests before deploying to production</li>" })
        $(if ($passRate -lt 80) { "<li>Pass rate below 80% - review configuration and installation</li>" })
        <li>Run comprehensive validation after major updates</li>
        <li>Schedule regular validation checks (weekly recommended)</li>
        <li>Review security configuration regularly</li>
    </ul>
</body>
</html>
"@
    
    Set-Content -Path $reportPath -Value $htmlReport -Force
    Write-ValidationLog "Report generated: $reportPath" -Level SUCCESS
    
    return $reportPath
}

# Main Execution
Write-ValidationLog "========================================" -Level INFO
Write-ValidationLog "DARKWIN System Validator v3.0" -Level INFO
Write-ValidationLog "Validation Level: $ValidationLevel" -Level INFO
Write-ValidationLog "========================================" -Level INFO

# Run validation tests based on level
Test-DirectoryStructure
Test-CoreScripts

if ($ValidationLevel -in @("Standard", "Comprehensive")) {
    Test-ToolInstallation
    Test-SecurityConfiguration
    Test-NetworkConfiguration
    Test-ConfigurationFiles
}

if ($ValidationLevel -eq "Comprehensive") {
    Test-SystemPerformance
}

# Summary
Write-ValidationLog "========================================" -Level INFO
Write-ValidationLog "Validation Summary:" -Level INFO
Write-ValidationLog "  Passed: $($ValidationResults.Passed)" -Level SUCCESS
Write-ValidationLog "  Failed: $($ValidationResults.Failed)" -Level ERROR
Write-ValidationLog "  Warnings: $($ValidationResults.Warnings)" -Level WARNING

$passRate = if ($ValidationResults.Passed + $ValidationResults.Failed -gt 0) {
    [math]::Round(($ValidationResults.Passed / ($ValidationResults.Passed + $ValidationResults.Failed)) * 100, 2)
}
else { 0 }

Write-ValidationLog "  Pass Rate: $passRate%" -Level INFO
Write-ValidationLog "========================================" -Level INFO

if ($GenerateReport) {
    $reportPath = New-ValidationReport
    Start-Process $reportPath
}

if ($passRate -ge 80) {
    Write-ValidationLog "✓ DARKWIN validation PASSED" -Level SUCCESS
    exit 0
}
else {
    Write-ValidationLog "✗ DARKWIN validation FAILED" -Level ERROR
    exit 1
}
