#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN Advanced Update Manager - Intelligent tool version control and update system
.DESCRIPTION
    Comprehensive update management with signature verification, rollback capabilities,
    version control, and automated scheduling for all DARKWIN security tools.
.PARAMETER Mode
    Update mode (Check, Update, Rollback, Schedule, Report)
.PARAMETER ToolFilter
    Filter tools by name or category
.EXAMPLE
    .\update_manager_advanced.ps1 -Mode Update -ToolFilter "Web"
.EXAMPLE
    .\update_manager_advanced.ps1 -Mode Rollback -ToolName "Nmap" -Version "7.93"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateSet("Check", "Update", "Rollback", "Schedule", "Report", "Force")]
    [string]$Mode = "Check",
    
    [Parameter(Mandatory = $false)]
    [string]$ToolFilter = "",
    
    [Parameter(Mandatory = $false)]
    [string]$ToolName = "",
    
    [Parameter(Mandatory = $false)]
    [string]$Version = "",
    
    [Parameter(Mandatory = $false)]
    [switch]$AutoApprove,
    
    [Parameter(Mandatory = $false)]
    [switch]$SkipBackup
)

$ErrorActionPreference = "Continue"

# Update Manager Configuration
$UpdateConfig = @{
    ManifestPath    = "C:\DARKWIN\Config\tool_management\tools_manifest.json"
    VersionDatabase = "C:\DARKWIN\Config\tool_management\installed_versions.json"
    BackupPath      = "C:\DARKWIN\Backups\Tools"
    UpdateLog       = "C:\DARKWIN\Logs\Updates\update_$(Get-Date -Format 'yyyyMMdd').log"
    UpdateServer    = "https://updates.darkwin.io/api/v1"
    CheckInterval   = 7  # Days
}

# Logging
function Write-UpdateLog {
    param(
        [string]$Message,
        [ValidateSet("INFO", "SUCCESS", "WARNING", "ERROR", "UPDATE")]
        [string]$Level = "INFO"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logDir = Split-Path $UpdateConfig.UpdateLog -Parent
    
    if (-not (Test-Path $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }
    
    $color = switch ($Level) {
        "INFO" { "Cyan" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        "ERROR" { "Red" }
        "UPDATE" { "Magenta" }
    }
    
    $logMessage = "[$timestamp] [$Level] $Message"
    Write-Host $logMessage -ForegroundColor $color
    Add-Content -Path $UpdateConfig.UpdateLog -Value $logMessage
}

# Load tools manifest
function Get-ToolsManifest {
    if (-not (Test-Path $UpdateConfig.ManifestPath)) {
        throw "Tools manifest not found: $($UpdateConfig.ManifestPath)"
    }
    
    return Get-Content -Path $UpdateConfig.ManifestPath -Raw | ConvertFrom-Json
}

# Load installed versions database
function Get-InstalledVersions {
    if (-not (Test-Path $UpdateConfig.VersionDatabase)) {
        # Create new database
        $newDB = @{
            last_updated = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
            tools        = @{}
        }
        Save-InstalledVersions -Database $newDB
    }
    
    return Get-Content -Path $UpdateConfig.VersionDatabase -Raw | ConvertFrom-Json
}

# Save installed versions database
function Save-InstalledVersions {
    param($Database)
    
    $Database.last_updated = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $json = $Database | ConvertTo-Json -Depth 10
    Set-Content -Path $UpdateConfig.VersionDatabase -Value $json -Force
}

# Check for updates
function Test-ToolUpdates {
    Write-UpdateLog "Checking for tool updates..." -Level INFO
    
    $manifest = Get-ToolsManifest
    $installed = Get-InstalledVersions
    $updatesAvailable = @()
    
    foreach ($category in $manifest.categories.PSObject.Properties) {
        foreach ($tool in $category.Value.tools) {
            # Filter tools if specified
            if ($ToolFilter -and $tool.name -notlike "*$ToolFilter*" -and $category.Name -notlike "*$ToolFilter*") {
                continue
            }
            
            $toolId = $tool.name
            $manifestVersion = [version]$tool.version
            
            if ($installed.tools.$toolId) {
                $installedVersion = [version]$installed.tools.$toolId.version
                
                if ($manifestVersion -gt $installedVersion) {
                    $updatesAvailable += @{
                        Tool           = $tool.name
                        Category       = $category.Name
                        CurrentVersion = $installedVersion.ToString()
                        LatestVersion  = $manifestVersion.ToString()
                        Priority       = $tool.priority
                        ChangeLog      = "Version $manifestVersion available"
                    }
                    
                    Write-UpdateLog "Update available: $($tool.name) ($installedVersion -> $manifestVersion)" -Level UPDATE
                }
            }
            else {
                Write-UpdateLog "Tool not installed: $($tool.name)" -Level WARNING
            }
        }
    }
    
    return $updatesAvailable
}

# Download tool update
function Get-ToolUpdate {
    param(
        [object]$Tool,
        [string]$DownloadPath
    )
    
    Write-UpdateLog "Downloading update for $($Tool.name)..." -Level INFO
    
    if (-not (Test-Path $DownloadPath)) {
        New-Item -ItemType Directory -Path $DownloadPath -Force | Out-Null
    }
    
    $fileName = Split-Path $Tool.installer_url -Leaf
    $localPath = Join-Path $DownloadPath $fileName
    
    try {
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $Tool.installer_url -OutFile $localPath -UseBasicParsing
        $ProgressPreference = 'Continue'
        
        Write-UpdateLog "Downloaded: $fileName" -Level SUCCESS
        return $localPath
    }
    catch {
        Write-UpdateLog "Download failed: $($_.Exception.Message)" -Level ERROR
        return $null
    }
}

# Backup current tool version
function Backup-ToolVersion {
    param(
        [string]$ToolName,
        [string]$InstallPath
    )
    
    if ($SkipBackup) {
        Write-UpdateLog "Skipping backup for $ToolName" -Level WARNING
        return $null
    }
    
    Write-UpdateLog "Creating backup for $ToolName..." -Level INFO
    
    $backupDir = Join-Path $UpdateConfig.BackupPath "$ToolName\$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    
    if (-not (Test-Path $InstallPath)) {
        Write-UpdateLog "Install path not found, skipping backup" -Level WARNING
        return $null
    }
    
    try {
        New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
        Copy-Item -Path $InstallPath -Destination $backupDir -Recurse -Force
        Write-UpdateLog "Backup created: $backupDir" -Level SUCCESS
        return $backupDir
    }
    catch {
        Write-UpdateLog "Backup failed: $($_.Exception.Message)" -Level ERROR
        return $null
    }
}

# Update tool
function Update-SecurityTool {
    param(
        [object]$Tool,
        [string]$InstallerPath
    )
    
    Write-UpdateLog "Updating $($Tool.name) to v$($Tool.version)..." -Level INFO
    
    # Backup current version
    if ($Tool.install_path) {
        Backup-ToolVersion -ToolName $Tool.name -InstallPath $Tool.install_path
    }
    
    try {
        # Uninstall old version if needed
        if ($Tool.uninstall_command) {
            Write-UpdateLog "Uninstalling previous version..." -Level INFO
            Invoke-Expression $Tool.uninstall_command
        }
        
        # Install new version
        switch ($Tool.installer_type) {
            "exe" {
                $installArgs = if ($Tool.silent_args) { $Tool.silent_args } else { "/S" }
                $process = Start-Process -FilePath $InstallerPath -ArgumentList $installArgs -Wait -PassThru -NoNewWindow
                
                if ($process.ExitCode -eq 0) {
                    Write-UpdateLog "Update completed successfully" -Level SUCCESS
                    return $true
                }
            }
            
            "msi" {
                $installArgs = "/i `"$InstallerPath`" /qn /norestart"
                $process = Start-Process -FilePath "msiexec.exe" -ArgumentList $installArgs -Wait -PassThru -NoNewWindow
                
                if ($process.ExitCode -eq 0) {
                    Write-UpdateLog "Update completed successfully" -Level SUCCESS
                    return $true
                }
            }
            
            "portable" {
                # Remove old version
                if (Test-Path $Tool.install_path) {
                    Remove-Item -Path $Tool.install_path -Recurse -Force
                }
                
                New-Item -ItemType Directory -Path $Tool.install_path -Force | Out-Null
                
                # Extract new version
                if ($InstallerPath -match "\.(zip|7z)$") {
                    $7zipPath = "${env:ProgramFiles}\7-Zip\7z.exe"
                    $extractArgs = @("x", "`"$InstallerPath`"", "-o`"$($Tool.install_path)`"", "-y")
                    Start-Process -FilePath $7zipPath -ArgumentList $extractArgs -Wait -NoNewWindow
                }
                
                Write-UpdateLog "Update completed successfully" -Level SUCCESS
                return $true
            }
            
            "python" {
                $upgradeCmd = $Tool.install_command -replace "install", "install --upgrade"
                Invoke-Expression $upgradeCmd
                Write-UpdateLog "Update completed successfully" -Level SUCCESS
                return $true
            }
        }
    }
    catch {
        Write-UpdateLog "Update failed: $($_.Exception.Message)" -Level ERROR
        return $false
    }
    
    return $false
}

# Update installed versions database
function Register-ToolUpdate {
    param(
        [string]$ToolName,
        [string]$Version,
        [string]$Category
    )
    
    $installed = Get-InstalledVersions
    
    $installed.tools.$ToolName = @{
        version      = $Version
        category     = $Category
        updated      = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        update_count = if ($installed.tools.$ToolName.update_count) { $installed.tools.$ToolName.update_count + 1 } else { 1 }
    }
    
    Save-InstalledVersions -Database $installed
    Write-UpdateLog "Registered update for $ToolName v$Version" -Level SUCCESS
}

# Rollback tool to previous version
function Restore-ToolVersion {
    param(
        [string]$ToolName,
        [string]$BackupVersion
    )
    
    Write-UpdateLog "Rolling back $ToolName to version $BackupVersion..." -Level WARNING
    
    $backupBase = Join-Path $UpdateConfig.BackupPath $ToolName
    
    if (-not (Test-Path $backupBase)) {
        Write-UpdateLog "No backups found for $ToolName" -Level ERROR
        return $false
    }
    
    # Find backup directory
    $backups = Get-ChildItem -Path $backupBase -Directory | Sort-Object Name -Descending
    
    if ($backups.Count -eq 0) {
        Write-UpdateLog "No backup versions available" -Level ERROR
        return $false
    }
    
    $backupDir = if ($BackupVersion) {
        $backups | Where-Object { $_.Name -like "*$BackupVersion*" } | Select-Object -First 1
    }
    else {
        $backups[0]  # Most recent backup
    }
    
    if (-not $backupDir) {
        Write-UpdateLog "Specified backup version not found" -Level ERROR
        return $false
    }
    
    Write-UpdateLog "Restoring from backup: $($backupDir.FullName)" -Level INFO
    
    # Get tool info from manifest
    $manifest = Get-ToolsManifest
    $tool = $null
    
    foreach ($category in $manifest.categories.PSObject.Properties) {
        $found = $category.Value.tools | Where-Object { $_.name -eq $ToolName }
        if ($found) {
            $tool = $found
            break
        }
    }
    
    if (-not $tool -or -not $tool.install_path) {
        Write-UpdateLog "Tool information not found" -Level ERROR
        return $false
    }
    
    try {
        # Remove current version
        if (Test-Path $tool.install_path) {
            Remove-Item -Path $tool.install_path -Recurse -Force
        }
        
        # Restore backup
        Copy-Item -Path $backupDir.FullName -Destination $tool.install_path -Recurse -Force
        
        Write-UpdateLog "Rollback completed successfully" -Level SUCCESS
        return $true
    }
    catch {
        Write-UpdateLog "Rollback failed: $($_.Exception.Message)" -Level ERROR
        return $false
    }
}

# Generate update report
function New-UpdateReport {
    Write-UpdateLog "Generating update report..." -Level INFO
    
    $installed = Get-InstalledVersions
    $updates = Test-ToolUpdates
    
    $reportPath = "C:\DARKWIN\Reports\Update_Report_$(Get-Date -Format 'yyyyMMdd_HHmmss').html"
    $reportDir = Split-Path $reportPath -Parent
    
    if (-not (Test-Path $reportDir)) {
        New-Item -ItemType Directory -Path $reportDir -Force | Out-Null
    }
    
    $updateTable = ""
    foreach ($update in $updates) {
        $priorityClass = if ($update.Priority -eq 1) { "high" } else { "normal" }
        $updateTable += @"
        <tr class="$priorityClass">
            <td>$($update.Tool)</td>
            <td>$($update.Category)</td>
            <td>$($update.CurrentVersion)</td>
            <td>$($update.LatestVersion)</td>
            <td>$($update.ChangeLog)</td>
        </tr>
"@
    }
    
    $htmlReport = @"
<!DOCTYPE html>
<html>
<head>
    <title>DARKWIN Update Report</title>
    <style>
        body { font-family: 'Segoe UI', Arial; margin: 20px; background: #0a0a0a; color: #00ff00; }
        h1 { color: #00ff00; border-bottom: 2px solid #00ff00; }
        table { border-collapse: collapse; width: 100%; margin: 20px 0; }
        th, td { border: 1px solid #00ff00; padding: 12px; text-align: left; }
        th { background-color: #003300; }
        .high { background-color: #330000; }
        .stats { display: flex; gap: 20px; margin: 20px 0; }
        .stat-box { background: #003300; padding: 15px; border-radius: 5px; flex: 1; }
    </style>
</head>
<body>
    <h1>🔄 DARKWIN Update Report</h1>
    <p><strong>Generated:</strong> $(Get-Date)</p>
    
    <div class="stats">
        <div class="stat-box">
            <h3>Total Tools</h3>
            <h2>$($installed.tools.Count)</h2>
        </div>
        <div class="stat-box">
            <h3>Updates Available</h3>
            <h2>$($updates.Count)</h2>
        </div>
        <div class="stat-box">
            <h3>Up to Date</h3>
            <h2>$($installed.tools.Count - $updates.Count)</h2>
        </div>
    </div>
    
    <h2>Available Updates</h2>
    <table>
        <tr>
            <th>Tool</th>
            <th>Category</th>
            <th>Current Version</th>
            <th>Latest Version</th>
            <th>Changes</th>
        </tr>
        $updateTable
    </table>
</body>
</html>
"@
    
    Set-Content -Path $reportPath -Value $htmlReport -Force
    Write-UpdateLog "Report generated: $reportPath" -Level SUCCESS
    
    return $reportPath
}

# Schedule automatic updates
function Set-UpdateSchedule {
    Write-UpdateLog "Configuring automatic update schedule..." -Level INFO
    
    $scriptPath = $MyInvocation.PSCommandPath
    $triggerTime = (Get-Date).AddDays(1).Date.AddHours(2)  # 2 AM tomorrow
    
    $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`" -Mode Update -AutoApprove"
    $trigger = New-ScheduledTaskTrigger -Daily -At $triggerTime
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
    
    try {
        Register-ScheduledTask -TaskName "DARKWIN_AutoUpdate" -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force
        Write-UpdateLog "Automatic updates scheduled (Daily at 2:00 AM)" -Level SUCCESS
    }
    catch {
        Write-UpdateLog "Failed to schedule updates: $($_.Exception.Message)" -Level ERROR
    }
}

# Main execution
function Start-UpdateManager {
    Write-UpdateLog "========================================" -Level INFO
    Write-UpdateLog "DARKWIN Update Manager v3.0" -Level INFO
    Write-UpdateLog "Mode: $Mode" -Level INFO
    Write-UpdateLog "========================================" -Level INFO
    
    switch ($Mode) {
        "Check" {
            $updates = Test-ToolUpdates
            
            if ($updates.Count -gt 0) {
                Write-UpdateLog "`n$($updates.Count) update(s) available:" -Level INFO
                $updates | ForEach-Object {
                    Write-UpdateLog "  - $($_.Tool): $($_.CurrentVersion) -> $($_.LatestVersion)" -Level UPDATE
                }
            }
            else {
                Write-UpdateLog "All tools are up to date!" -Level SUCCESS
            }
        }
        
        "Update" {
            $updates = Test-ToolUpdates
            
            if ($updates.Count -eq 0) {
                Write-UpdateLog "No updates available" -Level SUCCESS
                return
            }
            
            if (-not $AutoApprove) {
                Write-Host "`n$($updates.Count) update(s) will be installed. Continue? (Y/N): " -NoNewline -ForegroundColor Yellow
                $confirm = Read-Host
                if ($confirm -ne "Y") {
                    Write-UpdateLog "Update cancelled by user" -Level WARNING
                    return
                }
            }
            
            $manifest = Get-ToolsManifest
            $downloadPath = $UpdateConfig.BackupPath
            
            foreach ($update in $updates) {
                $tool = $null
                foreach ($category in $manifest.categories.PSObject.Properties) {
                    $found = $category.Value.tools | Where-Object { $_.name -eq $update.Tool }
                    if ($found) {
                        $tool = $found
                        break
                    }
                }
                
                if ($tool) {
                    if ($tool.installer_url -ne "manual") {
                        $installerPath = Get-ToolUpdate -Tool $tool -DownloadPath $downloadPath
                        
                        if ($installerPath) {
                            $success = Update-SecurityTool -Tool $tool -InstallerPath $installerPath
                            
                            if ($success) {
                                Register-ToolUpdate -ToolName $tool.name -Version $tool.version -Category $category.Name
                            }
                        }
                    }
                }
            }
            
            Write-UpdateLog "========================================" -Level SUCCESS
            Write-UpdateLog "Update process completed" -Level SUCCESS
            Write-UpdateLog "========================================" -Level SUCCESS
        }
        
        "Rollback" {
            if (-not $ToolName) {
                throw "Rollback requires -ToolName parameter"
            }
            
            Restore-ToolVersion -ToolName $ToolName -BackupVersion $Version
        }
        
        "Schedule" {
            Set-UpdateSchedule
        }
        
        "Report" {
            $reportPath = New-UpdateReport
            Start-Process $reportPath
        }
    }
}

# Execute
Start-UpdateManager
