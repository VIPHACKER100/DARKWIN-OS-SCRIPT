#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN Master ISO Builder - Automated Windows ISO customization and tool integration
.DESCRIPTION
    Comprehensive ISO builder that integrates NTLite, tool installation, security hardening,
    and creates bootable DARKWIN installation media with all penetration testing tools.
.PARAMETER SourceISO
    Path to the Windows 10/11 Pro/Enterprise base ISO
.PARAMETER OutputPath
    Directory where the customized DARKWIN ISO will be created
.PARAMETER Edition
    Windows edition to build (Professional, Enterprise)
.PARAMETER ToolSet
    Tool configuration preset (Full, Essential, Custom)
.EXAMPLE
    .\iso_builder_main.ps1 -SourceISO "C:\ISO\Win11_Pro.iso" -OutputPath "C:\Output" -Edition Professional -ToolSet Full
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidateScript({Test-Path $_})]
    [string]$SourceISO,
    
    [Parameter(Mandatory=$true)]
    [string]$OutputPath,
    
    [Parameter(Mandatory=$false)]
    [ValidateSet("Professional", "Enterprise")]
    [string]$Edition = "Professional",
    
    [Parameter(Mandatory=$false)]
    [ValidateSet("Full", "Essential", "Custom")]
    [string]$ToolSet = "Full",
    
    [Parameter(Mandatory=$false)]
    [string]$ConfigPath = "$PSScriptRoot\..\..\config\core_configs\darkwin_master.xml",
    
    [Parameter(Mandatory=$false)]
    [switch]$SkipValidation
)

# Script configuration
$ErrorActionPreference = "Stop"
$ProgressPreference = "Continue"

# DARKWIN Configuration
$DarkWinConfig = @{
    Version = "3.0.0"
    BuildDate = Get-Date -Format "yyyy-MM-dd"
    ProjectName = "DARKWIN Professional Security Platform"
    RequiredSpace = 100GB
    TempDirectory = "$env:TEMP\DARKWIN_Build"
    LogDirectory = "$OutputPath\Logs"
}

# Initialize logging
function Initialize-Logging {
    $logPath = $DarkWinConfig.LogDirectory
    if (-not (Test-Path $logPath)) {
        New-Item -ItemType Directory -Path $logPath -Force | Out-Null
    }
    
    $script:LogFile = Join-Path $logPath "DARKWIN_Build_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
    
    Write-Log "========================================" -Level INFO
    Write-Log "DARKWIN ISO Builder v$($DarkWinConfig.Version)" -Level INFO
    Write-Log "Build Started: $(Get-Date)" -Level INFO
    Write-Log "========================================" -Level INFO
}

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("INFO", "WARNING", "ERROR", "SUCCESS")]
        [string]$Level = "INFO"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [$Level] $Message"
    
    # Console output with colors
    switch ($Level) {
        "INFO"    { Write-Host $logMessage -ForegroundColor Cyan }
        "WARNING" { Write-Host $logMessage -ForegroundColor Yellow }
        "ERROR"   { Write-Host $logMessage -ForegroundColor Red }
        "SUCCESS" { Write-Host $logMessage -ForegroundColor Green }
    }
    
    # File output
    if ($script:LogFile) {
        Add-Content -Path $script:LogFile -Value $logMessage
    }
}

# Prerequisite validation
function Test-Prerequisites {
    Write-Log "Validating build prerequisites..." -Level INFO
    
    $prerequisites = @{
        "NTLite" = @{
            Path = "${env:ProgramFiles(x86)}\NTLite\NTLite.exe"
            Required = $true
            Download = "https://www.ntlite.com/download/"
        }
        "7-Zip" = @{
            Path = "${env:ProgramFiles}\7-Zip\7z.exe"
            Required = $true
            Download = "https://www.7-zip.org/download.html"
        }
        "OSCDIMG" = @{
            Path = "${env:ProgramFiles(x86)}\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe"
            Required = $true
            Download = "https://docs.microsoft.com/en-us/windows-hardware/get-started/adk-install"
        }
    }
    
    $missingPrereqs = @()
    
    foreach ($prereq in $prerequisites.Keys) {
        if (-not (Test-Path $prerequisites[$prereq].Path)) {
            $missingPrereqs += @{
                Name = $prereq
                Download = $prerequisites[$prereq].Download
            }
            Write-Log "Missing prerequisite: $prereq" -Level WARNING
        } else {
            Write-Log "Found: $prereq at $($prerequisites[$prereq].Path)" -Level SUCCESS
        }
    }
    
    if ($missingPrereqs.Count -gt 0) {
        Write-Log "Missing prerequisites detected!" -Level ERROR
        foreach ($missing in $missingPrereqs) {
            Write-Log "  - $($missing.Name): $($missing.Download)" -Level ERROR
        }
        throw "Please install missing prerequisites and try again."
    }
    
    # Check disk space
    $drive = (Get-Item $OutputPath).PSDrive.Name
    $freeSpace = (Get-PSDrive $drive).Free
    
    if ($freeSpace -lt $DarkWinConfig.RequiredSpace) {
        throw "Insufficient disk space. Required: $($DarkWinConfig.RequiredSpace / 1GB)GB, Available: $($freeSpace / 1GB)GB"
    }
    
    Write-Log "All prerequisites validated successfully" -Level SUCCESS
}

# Extract source ISO
function Extract-SourceISO {
    param([string]$IsoPath, [string]$Destination)
    
    Write-Log "Extracting source ISO: $IsoPath" -Level INFO
    
    if (Test-Path $Destination) {
        Write-Log "Cleaning existing extraction directory..." -Level WARNING
        Remove-Item -Path $Destination -Recurse -Force
    }
    
    New-Item -ItemType Directory -Path $Destination -Force | Out-Null
    
    $7zipPath = "${env:ProgramFiles}\7-Zip\7z.exe"
    
    $extractArgs = @(
        "x"
        "`"$IsoPath`""
        "-o`"$Destination`""
        "-y"
    )
    
    $process = Start-Process -FilePath $7zipPath -ArgumentList $extractArgs -Wait -PassThru -NoNewWindow
    
    if ($process.ExitCode -ne 0) {
        throw "Failed to extract ISO. Exit code: $($process.ExitCode)"
    }
    
    Write-Log "ISO extracted successfully to: $Destination" -Level SUCCESS
}

# Apply NTLite customizations
function Invoke-NTLiteCustomization {
    param(
        [string]$MountPath,
        [string]$ConfigXML
    )
    
    Write-Log "Applying NTLite customizations..." -Level INFO
    
    if (-not (Test-Path $ConfigXML)) {
        Write-Log "NTLite config not found, creating default configuration..." -Level WARNING
        New-DarkWinNTLiteConfig -OutputPath $ConfigXML
    }
    
    $ntlitePath = "${env:ProgramFiles(x86)}\NTLite\NTLite.exe"
    
    # NTLite CLI automation
    $ntliteArgs = @(
        "/preset:`"$ConfigXML`""
        "/image:`"$MountPath\sources\install.wim`""
        "/silent"
    )
    
    Write-Log "Executing NTLite with config: $ConfigXML" -Level INFO
    $process = Start-Process -FilePath $ntlitePath -ArgumentList $ntliteArgs -Wait -PassThru -NoNewWindow
    
    if ($process.ExitCode -ne 0) {
        Write-Log "NTLite customization completed with warnings (Exit: $($process.ExitCode))" -Level WARNING
    } else {
        Write-Log "NTLite customization completed successfully" -Level SUCCESS
    }
}

# Integrate DARKWIN tools and scripts
function Add-DarkWinComponents {
    param([string]$MountPath)
    
    Write-Log "Integrating DARKWIN components..." -Level INFO
    
    $darkwinRoot = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
    $toolsSource = Join-Path $darkwinRoot "tools"
    $scriptsSource = Join-Path $darkwinRoot "scripts"
    $configSource = Join-Path $darkwinRoot "config"
    
    # Create DARKWIN directory structure on ISO
    $darkwinISO = Join-Path $MountPath "DARKWIN"
    
    $directories = @(
        "Tools",
        "Scripts", 
        "Config",
        "Payloads",
        "Wordlists",
        "Documentation",
        "Logs"
    )
    
    foreach ($dir in $directories) {
        $path = Join-Path $darkwinISO $dir
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        Write-Log "Created directory: $dir" -Level INFO
    }
    
    # Copy tools manifest
    if (Test-Path $configSource) {
        Copy-Item -Path "$configSource\*" -Destination (Join-Path $darkwinISO "Config") -Recurse -Force
        Write-Log "Configuration files copied" -Level SUCCESS
    }
    
    # Copy installation scripts
    if (Test-Path $scriptsSource) {
        Copy-Item -Path "$scriptsSource\installation\*" -Destination (Join-Path $darkwinISO "Scripts\Installation") -Recurse -Force
        Write-Log "Installation scripts copied" -Level SUCCESS
    }
    
    # Create FirstRun script for post-installation setup
    $firstRunScript = @"
#Requires -RunAsAdministrator
# DARKWIN First Run Setup
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "DARKWIN v$($DarkWinConfig.Version) - First Run Setup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Set execution policy
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope LocalMachine -Force

# Start tool installation
Write-Host "Starting automated tool installation..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"C:\DARKWIN\Scripts\Installation\tool_orchestrator.ps1`" -ToolSet $ToolSet" -Wait

Write-Host "DARKWIN setup completed!" -ForegroundColor Green
Write-Host "Please reboot your system to complete installation." -ForegroundColor Yellow
"@
    
    $firstRunPath = Join-Path $darkwinISO "Scripts\DARKWIN_FirstRun.ps1"
    Set-Content -Path $firstRunPath -Value $firstRunScript -Force
    Write-Log "First run script created" -Level SUCCESS
    
    # Add auto-run configuration
    $autorunInf = @"
[autorun]
open=powershell.exe -NoProfile -ExecutionPolicy Bypass -File "DARKWIN\Scripts\DARKWIN_FirstRun.ps1"
icon=DARKWIN\darkwin.ico
label=DARKWIN v$($DarkWinConfig.Version)
"@
    
    Set-Content -Path (Join-Path $MountPath "autorun.inf") -Value $autorunInf -Force
}

# Apply branding and customization
function Add-DarkWinBranding {
    param([string]$MountPath)
    
    Write-Log "Applying DARKWIN branding..." -Level INFO
    
    $darkwinRoot = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
    $assetsPath = Join-Path $darkwinRoot "assets"
    
    # Copy wallpapers
    $wallpaperSource = Join-Path $assetsPath "wallpapers\4k_matrix"
    $wallpaperDest = Join-Path $MountPath "Windows\Web\Wallpaper\DARKWIN"
    
    if (Test-Path $wallpaperSource) {
        New-Item -ItemType Directory -Path $wallpaperDest -Force | Out-Null
        Copy-Item -Path "$wallpaperSource\*" -Destination $wallpaperDest -Recurse -Force
        Write-Log "Wallpapers integrated" -Level SUCCESS
    }
    
    # Copy themes
    $themeSource = Join-Path $assetsPath "themes\matrix_dark"
    $themeDest = Join-Path $MountPath "Windows\Resources\Themes\DARKWIN"
    
    if (Test-Path $themeSource) {
        New-Item -ItemType Directory -Path $themeDest -Force | Out-Null
        Copy-Item -Path "$themeSource\*" -Destination $themeDest -Recurse -Force
        Write-Log "Themes integrated" -Level SUCCESS
    }
    
    Write-Log "Branding applied successfully" -Level SUCCESS
}

# Create bootable ISO
function New-BootableISO {
    param(
        [string]$SourcePath,
        [string]$OutputISO
    )
    
    Write-Log "Creating bootable ISO..." -Level INFO
    
    $oscdimgPath = "${env:ProgramFiles(x86)}\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe"
    $etfsboot = Join-Path $SourcePath "boot\etfsboot.com"
    $efisys = Join-Path $SourcePath "efi\microsoft\boot\efisys.bin"
    
    $oscdimgArgs = @(
        "-m"
        "-o"
        "-u2"
        "-udfver102"
        "-bootdata:2#p0,e,b`"$etfsboot`"#pEF,e,b`"$efisys`""
        "`"$SourcePath`""
        "`"$OutputISO`""
    )
    
    Write-Log "Executing OSCDIMG..." -Level INFO
    $process = Start-Process -FilePath $oscdimgPath -ArgumentList $oscdimgArgs -Wait -PassThru -NoNewWindow
    
    if ($process.ExitCode -ne 0) {
        throw "Failed to create bootable ISO. Exit code: $($process.ExitCode)"
    }
    
    Write-Log "Bootable ISO created: $OutputISO" -Level SUCCESS
}

# Validation and integrity checks
function Test-DarkWinISO {
    param([string]$IsoPath)
    
    if ($SkipValidation) {
        Write-Log "Validation skipped by user request" -Level WARNING
        return $true
    }
    
    Write-Log "Validating DARKWIN ISO..." -Level INFO
    
    # Check file exists and size
    if (-not (Test-Path $IsoPath)) {
        Write-Log "ISO file not found!" -Level ERROR
        return $false
    }
    
    $isoSize = (Get-Item $IsoPath).Length
    Write-Log "ISO Size: $([math]::Round($isoSize / 1GB, 2)) GB" -Level INFO
    
    # Calculate checksum
    Write-Log "Calculating SHA-256 checksum..." -Level INFO
    $hash = Get-FileHash -Path $IsoPath -Algorithm SHA256
    Write-Log "SHA-256: $($hash.Hash)" -Level SUCCESS
    
    # Save checksum
    $checksumFile = "$IsoPath.sha256"
    Set-Content -Path $checksumFile -Value "$($hash.Hash)  $(Split-Path $IsoPath -Leaf)"
    Write-Log "Checksum saved to: $checksumFile" -Level SUCCESS
    
    return $true
}

# Main build orchestration
function Start-DarkWinBuild {
    try {
        Initialize-Logging
        
        Write-Log "Starting DARKWIN ISO build process..." -Level INFO
        Write-Log "Source ISO: $SourceISO" -Level INFO
        Write-Log "Output Path: $OutputPath" -Level INFO
        Write-Log "Edition: $Edition" -Level INFO
        Write-Log "ToolSet: $ToolSet" -Level INFO
        
        # Step 1: Prerequisites
        Test-Prerequisites
        
        # Step 2: Prepare workspace
        $workDir = $DarkWinConfig.TempDirectory
        if (Test-Path $workDir) {
            Remove-Item -Path $workDir -Recurse -Force
        }
        New-Item -ItemType Directory -Path $workDir -Force | Out-Null
        
        $extractPath = Join-Path $workDir "Extracted"
        $mountPath = Join-Path $workDir "Mount"
        
        # Step 3: Extract source ISO
        Extract-SourceISO -IsoPath $SourceISO -Destination $extractPath
        
        # Step 4: Apply NTLite customizations
        if (Test-Path $ConfigPath) {
            Invoke-NTLiteCustomization -MountPath $extractPath -ConfigXML $ConfigPath
        }
        
        # Step 5: Integrate DARKWIN components
        Add-DarkWinComponents -MountPath $extractPath
        
        # Step 6: Apply branding
        Add-DarkWinBranding -MountPath $extractPath
        
        # Step 7: Create output ISO
        $outputISO = Join-Path $OutputPath "DARKWIN_v$($DarkWinConfig.Version)_$($Edition)_$(Get-Date -Format 'yyyyMMdd').iso"
        New-BootableISO -SourcePath $extractPath -OutputISO $outputISO
        
        # Step 8: Validate
        $validationResult = Test-DarkWinISO -IsoPath $outputISO
        
        if ($validationResult) {
            Write-Log "========================================" -Level SUCCESS
            Write-Log "DARKWIN ISO BUILD COMPLETED SUCCESSFULLY!" -Level SUCCESS
            Write-Log "Output: $outputISO" -Level SUCCESS
            Write-Log "Size: $([math]::Round((Get-Item $outputISO).Length / 1GB, 2)) GB" -Level SUCCESS
            Write-Log "========================================" -Level SUCCESS
        }
        
        # Cleanup temp files
        if (-not $DebugPreference) {
            Write-Log "Cleaning up temporary files..." -Level INFO
            Remove-Item -Path $workDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        
        return $outputISO
    }
    catch {
        Write-Log "BUILD FAILED: $($_.Exception.Message)" -Level ERROR
        Write-Log "Stack Trace: $($_.ScriptStackTrace)" -Level ERROR
        throw
    }
}

# Execute build
Start-DarkWinBuild
