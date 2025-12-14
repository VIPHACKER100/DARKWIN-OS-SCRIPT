#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN License Compliance Manager - Automated license tracking and validation
.DESCRIPTION
    Comprehensive license management system for tracking tool licenses, compliance status,
    and generating license reports for auditing and legal compliance.
.PARAMETER Action
    Action to perform (Scan, Report, Check, Update, Export)
.EXAMPLE
    .\license_manager.ps1 -Action Scan
.EXAMPLE
    .\license_manager.ps1 -Action Report -OutputPath "C:\Reports\license_report.html"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateSet("Scan", "Report", "Check", "Update", "Export", "Validate")]
    [string]$Action = "Scan",
    
    [Parameter(Mandatory = $false)]
    [string]$ToolName = "",
    
    [Parameter(Mandatory = $false)]
    [string]$OutputPath = "C:\DARKWIN\Reports\License_Report.html"
)

$ErrorActionPreference = "Continue"

$LicenseConfig = @{
    DatabasePath = "C:\DARKWIN\Config\tool_management\license_compliance.json"
    LogPath      = "C:\DARKWIN\Logs\Licensing\license_$(Get-Date -Format 'yyyyMMdd').log"
}

# License categories
$LicenseTypes = @{
    "OpenSource" = @("GPL-2.0", "GPL-3.0", "MIT", "Apache-2.0", "BSD-2-Clause", "BSD-3-Clause", "AGPL-3.0")
    "Commercial" = @("Proprietary", "Commercial", "Enterprise")
    "Freemium"   = @("Community", "Free", "Freemium")
    "Custom"     = @("Custom", "Other")
}

# Logging
function Write-LicenseLog {
    param([string]$Message, [string]$Level = "INFO")
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logDir = Split-Path $LicenseConfig.LogPath -Parent
    
    if (-not (Test-Path $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }
    
    $color = switch ($Level) {
        "INFO" { "Cyan" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        "ERROR" { "Red" }
        "COMPLIANCE" { "Magenta" }
    }
    
    $logMessage = "[$timestamp] [$Level] $Message"
    Write-Host $logMessage -ForegroundColor $color
    Add-Content -Path $LicenseConfig.LogPath -Value $logMessage
}

# Load license database
function Get-LicenseDatabase {
    if (-not (Test-Path $LicenseConfig.DatabasePath)) {
        Write-LicenseLog "Creating new license database..." -Level WARNING
        return @{
            last_updated      = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
            tools             = @{}
            compliance_status = "Unknown"
        }
    }
    
    return Get-Content -Path $LicenseConfig.DatabasePath -Raw | ConvertFrom-Json
}

# Save license database
function Save-LicenseDatabase {
    param($Database)
    
    $Database.last_updated = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $json = $Database | ConvertTo-Json -Depth 10
    Set-Content -Path $LicenseConfig.DatabasePath -Value $json -Force
}

# Scan tools for license information
function Start-LicenseScan {
    Write-LicenseLog "Scanning tools for license information..." -Level INFO
    
    $manifestPath = "C:\DARKWIN\Config\tool_management\tools_manifest.json"
    if (-not (Test-Path $manifestPath)) {
        Write-LicenseLog "Tools manifest not found!" -Level ERROR
        return
    }
    
    $manifest = Get-Content -Path $manifestPath -Raw | ConvertFrom-Json
    $licenseDB = Get-LicenseDatabase
    
    $totalTools = 0
    $licensedTools = 0
    $unlicensedTools = 0
    
    foreach ($category in $manifest.categories.PSObject.Properties) {
        foreach ($tool in $category.Value.tools) {
            $totalTools++
            
            $licenseInfo = @{
                name                = $tool.name
                version             = $tool.version
                category            = $category.Name
                license_type        = $tool.license
                license_category    = Get-LicenseCategory -LicenseType $tool.license
                requires_purchase   = if ($tool.requires_license) { $true } else { $false }
                compliance_approved = if ($tool.compliance_approved) { $true } else { $false }
                last_checked        = (Get-Date).ToString("yyyy-MM-dd")
                status              = "Active"
            }
            
            if ($tool.license) {
                $licensedTools++
                $licenseInfo.status = "Licensed"
            }
            else {
                $unlicensedTools++
                $licenseInfo.status = "Unknown"
                Write-LicenseLog "No license info for $($tool.name)" -Level WARNING
            }
            
            $licenseDB.tools.($tool.name) = $licenseInfo
        }
    }
    
    # Update compliance status
    $complianceRate = [math]::Round(($licensedTools / $totalTools) * 100, 2)
    $licenseDB.compliance_status = if ($complianceRate -gt 90) { "Compliant" } 
    elseif ($complianceRate -gt 75) { "Mostly Compliant" }
    else { "Non-Compliant" }
    
    Save-LicenseDatabase -Database $licenseDB
    
    Write-LicenseLog "Scan complete:" -Level SUCCESS
    Write-LicenseLog "  Total Tools: $totalTools" -Level INFO
    Write-LicenseLog "  Licensed: $licensedTools" -Level SUCCESS
    Write-LicenseLog "  Unknown: $unlicensedTools" -Level WARNING
    Write-LicenseLog "  Compliance Rate: $complianceRate%" -Level INFO
}

# Get license category
function Get-LicenseCategory {
    param([string]$LicenseType)
    
    foreach ($category in $LicenseTypes.Keys) {
        if ($LicenseTypes[$category] -contains $LicenseType) {
            return $category
        }
    }
    
    return "Unknown"
}

# Check specific tool license
function Test-ToolLicense {
    param([string]$ToolName)
    
    $licenseDB = Get-LicenseDatabase
    
    if ($licenseDB.tools.$ToolName) {
        $license = $licenseDB.tools.$ToolName
        
        Write-LicenseLog "License Information for $ToolName" -Level INFO
        Write-Host "`nTool: $($license.name)" -ForegroundColor Cyan
        Write-Host "Version: $($license.version)" -ForegroundColor White
        Write-Host "License Type: $($license.license_type)" -ForegroundColor Yellow
        Write-Host "Category: $($license.license_category)" -ForegroundColor White
        Write-Host "Requires Purchase: $(if ($license.requires_purchase) {'Yes'} else {'No'})" -ForegroundColor $(if ($license.requires_purchase) { 'Red' } else { 'Green' })
        Write-Host "Compliance Approved: $(if ($license.compliance_approved) {'Yes'} else {'No'})" -ForegroundColor $(if ($license.compliance_approved) { 'Green' } else { 'Yellow' })
        Write-Host "Last Checked: $($license.last_checked)" -ForegroundColor Gray
        
        return $license
    }
    else {
        Write-LicenseLog "License information not found for $ToolName" -Level ERROR
        return $null
    }
}

# Generate compliance report
function New-LicenseReport {
    param([string]$OutputPath)
    
    Write-LicenseLog "Generating license compliance report..." -Level INFO
    
    $licenseDB = Get-LicenseDatabase
    $toolsList = ""
    
    # Group tools by license category
    $grouped = @{}
    foreach ($toolName in $licenseDB.tools.PSObject.Properties.Name) {
        $tool = $licenseDB.tools.$toolName
        $category = $tool.license_category
        
        if (-not $grouped[$category]) {
            $grouped[$category] = @()
        }
        $grouped[$category] += $tool
    }
    
    # Generate HTML tables for each category
    foreach ($category in $grouped.Keys | Sort-Object) {
        $toolsList += "<h3>$category Licenses</h3><table>"
        $toolsList += "<tr><th>Tool</th><th>Version</th><th>License</th><th>Requires Purchase</th><th>Compliance</th></tr>"
        
        foreach ($tool in ($grouped[$category] | Sort-Object name)) {
            $purchaseIcon = if ($tool.requires_purchase) { "⚠️" } else { "✅" }
            $complianceIcon = if ($tool.compliance_approved) { "✅" } else { "⚠️" }
            
            $toolsList += @"
            <tr>
                <td>$($tool.name)</td>
                <td>$($tool.version)</td>
                <td>$($tool.license_type)</td>
                <td style="text-align: center;">$purchaseIcon</td>
                <td style="text-align: center;">$complianceIcon</td>
            </tr>
"@
        }
        $toolsList += "</table>"
    }
    
    # Calculate statistics
    $totalTools = $licenseDB.tools.PSObject.Properties.Name.Count
    $openSource = ($licenseDB.tools.PSObject.Properties.Value | Where-Object { $_.license_category -eq "OpenSource" }).Count
    $commercial = ($licenseDB.tools.PSObject.Properties.Value | Where-Object { $_.license_category -eq "Commercial" }).Count
    $freemium = ($licenseDB.tools.PSObject.Properties.Value | Where-Object { $_.license_category -eq "Freemium" }).Count
    $requiresPurchase = ($licenseDB.tools.PSObject.Properties.Value | Where-Object { $_.requires_purchase }).Count
    $compliant = ($licenseDB.tools.PSObject.Properties.Value | Where-Object { $_.compliance_approved }).Count
    
    $htmlReport = @"
<!DOCTYPE html>
<html>
<head>
    <title>DARKWIN License Compliance Report</title>
    <style>
        body { font-family: 'Segoe UI', Arial; margin: 20px; background: #0a0a0a; color: #00ff00; }
        h1 { color: #00ff00; border-bottom: 2px solid #00ff00; }
        h2, h3 { color: #00cc00; }
        table { border-collapse: collapse; width: 100%; margin: 20px 0; }
        th, td { border: 1px solid #00ff00; padding: 12px; text-align: left; }
        th { background-color: #003300; }
        .stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 20px; margin: 20px 0; }
        .stat-box { background: #003300; padding: 20px; border-radius: 5px; text-align: center; }
        .stat-box h3 { margin: 0 0 10px 0; }
        .stat-box .number { font-size: 2em; font-weight: bold; }
        .compliance-status { padding: 10px; background: #003300; border-left: 4px solid #00ff00; margin: 20px 0; }
    </style>
</head>
<body>
    <h1>📜 DARKWIN License Compliance Report</h1>
    <p><strong>Generated:</strong> $(Get-Date)</p>
    <p><strong>Last Updated:</strong> $($licenseDB.last_updated)</p>
    
    <div class="compliance-status">
        <h2>Overall Compliance Status: $($licenseDB.compliance_status)</h2>
    </div>
    
    <div class="stats">
        <div class="stat-box">
            <h3>Total Tools</h3>
            <div class="number">$totalTools</div>
        </div>
        <div class="stat-box">
            <h3>Open Source</h3>
            <div class="number" style="color: #00ff00;">$openSource</div>
        </div>
        <div class="stat-box">
            <h3>Commercial</h3>
            <div class="number" style="color: #ffaa00;">$commercial</div>
        </div>
        <div class="stat-box">
            <h3>Freemium</h3>
            <div class="number" style="color: #00aaff;">$freemium</div>
        </div>
        <div class="stat-box">
            <h3>Requires Purchase</h3>
            <div class="number" style="color: #ff6600;">$requiresPurchase</div>
        </div>
        <div class="stat-box">
            <h3>Compliance Approved</h3>
            <div class="number" style="color: #00ff00;">$compliant</div>
        </div>
    </div>
    
    <h2>License Breakdown</h2>
    $toolsList
    
    <h2>Compliance Notes</h2>
    <ul>
        <li>All open-source licenses must comply with their respective terms</li>
        <li>Commercial tools require valid licenses for enterprise use</li>
        <li>Community/Free editions may have usage restrictions</li>
        <li>Regular license audits recommended (quarterly)</li>
        <li>Maintain procurement records for all purchased licenses</li>
    </ul>
    
    <h2>Recommendations</h2>
    <ul>
        <li>Review all tools marked "Requires Purchase" for valid licensing</li>
        <li>Ensure GPL compliance for modified open-source tools</li>
        <li>Document all commercial tool licenses and renewal dates</li>
        <li>Consider open-source alternatives for non-compliant commercial tools</li>
        <li>Implement license tracking system for team members</li>
    </ul>
</body>
</html>
"@
    
    $reportDir = Split-Path $OutputPath -Parent
    if (-not (Test-Path $reportDir)) {
        New-Item -ItemType Directory -Path $reportDir -Force | Out-Null
    }
    
    Set-Content -Path $OutputPath -Value $htmlReport -Force
    Write-LicenseLog "Report generated: $OutputPath" -Level SUCCESS
    
    return $OutputPath
}

# Main execution
Write-LicenseLog "========================================" -Level INFO
Write-LicenseLog "DARKWIN License Compliance Manager" -Level INFO
Write-LicenseLog "Action: $Action" -Level INFO
Write-LicenseLog "========================================" -Level INFO

switch ($Action) {
    "Scan" {
        Start-LicenseScan
    }
    
    "Report" {
        $reportPath = New-LicenseReport -OutputPath $OutputPath
        Start-Process $reportPath
    }
    
    "Check" {
        if (-not $ToolName) {
            Write-LicenseLog "Check action requires -ToolName parameter" -Level ERROR
        }
        else {
            Test-ToolLicense -ToolName $ToolName
        }
    }
    
    "Update" {
        Write-LicenseLog "Updating license database from manifest..." -Level INFO
        Start-LicenseScan
    }
    
    "Export" {
        $licenseDB = Get-LicenseDatabase
        $exportPath = "C:\DARKWIN\Backups\license_compliance_$(Get-Date -Format 'yyyyMMdd').json"
        
        $exportDir = Split-Path $exportPath -Parent
        if (-not (Test-Path $exportDir)) {
            New-Item -ItemType Directory -Path $exportDir -Force | Out-Null
        }
        
        $licenseDB | ConvertTo-Json -Depth 10 | Set-Content -Path $exportPath -Force
        Write-LicenseLog "License database exported: $exportPath" -Level SUCCESS
    }
    
    "Validate" {
        $licenseDB = Get-LicenseDatabase
        $issues = @()
        
        foreach ($toolName in $licenseDB.tools.PSObject.Properties.Name) {
            $tool = $licenseDB.tools.$toolName
            
            if (-not $tool.license_type) {
                $issues += "Missing license type for $toolName"
            }
            
            if ($tool.requires_purchase -and -not $tool.compliance_approved) {
                $issues += "Commercial tool $toolName may require license validation"
            }
        }
        
        if ($issues.Count -eq 0) {
            Write-LicenseLog "No compliance issues found" -Level SUCCESS
        }
        else {
            Write-LicenseLog "Found $($issues.Count) compliance issues:" -Level WARNING
            foreach ($issue in $issues) {
                Write-LicenseLog "  - $issue" -Level WARNING
            }
        }
    }
}

Write-LicenseLog "========================================" -Level SUCCESS
Write-LicenseLog "License management completed" -Level SUCCESS
Write-LicenseLog "========================================" -Level SUCCESS
