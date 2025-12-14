#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN Tool Installation Orchestrator - Automated security tool deployment
.DESCRIPTION
    Comprehensive tool installation system with dependency resolution, parallel execution,
    signature verification, and post-installation configuration for 800+ penetration testing tools.
.PARAMETER ToolSet
    Predefined tool collection (Full, Essential, Custom, Web, Wireless, Forensics, Cloud)
.PARAMETER CustomTools
    Array of specific tools to install when using Custom toolset
.PARAMETER MaxParallelJobs
    Maximum number of concurrent installation jobs
.EXAMPLE
    .\tool_orchestrator.ps1 -ToolSet Full
.EXAMPLE
    .\tool_orchestrator.ps1 -ToolSet Custom -CustomTools @("nmap", "burpsuite", "metasploit")
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("Full", "Essential", "Custom", "Web", "Wireless", "Forensics", "Cloud", "Mobile")]
    [string]$ToolSet = "Full",
    
    [Parameter(Mandatory=$false)]
    [string[]]$CustomTools = @(),
    
    [Parameter(Mandatory=$false)]
    [int]$MaxParallelJobs = 4,
    
    [Parameter(Mandatory=$false)]
    [switch]$SkipSignatureValidation,
    
    [Parameter(Mandatory=$false)]
    [switch]$OfflineMode,
    
    [Parameter(Mandatory=$false)]
    [string]$ToolManifestPath = "C:\DARKWIN\Config\tool_management\tools_manifest.json"
)

$ErrorActionPreference = "Continue"
$Global:InstallationStats = @{
    Total = 0
    Successful = 0
    Failed = 0
    Skipped = 0
    StartTime = Get-Date
}

# Logging functions
function Write-InstallLog {
    param(
        [string]$Message,
        [ValidateSet("INFO", "SUCCESS", "WARNING", "ERROR", "DEBUG")]
        [string]$Level = "INFO",
        [string]$Tool = ""
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logDir = "C:\DARKWIN\Logs\Installation"
    
    if (-not (Test-Path $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }
    
    $logFile = Join-Path $logDir "tool_installation_$(Get-Date -Format 'yyyyMMdd').log"
    $toolPrefix = if ($Tool) { "[$Tool] " } else { "" }
    $logMessage = "[$timestamp] [$Level] $toolPrefix$Message"
    
    # Console output
    $color = switch ($Level) {
        "INFO" { "Cyan" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        "ERROR" { "Red" }
        "DEBUG" { "Gray" }
    }
    
    Write-Host $logMessage -ForegroundColor $color
    Add-Content -Path $logFile -Value $logMessage
}

# Load tools manifest
function Get-ToolsManifest {
    param([string]$Path)
    
    Write-InstallLog "Loading tools manifest from: $Path" -Level INFO
    
    if (-not (Test-Path $Path)) {
        Write-InstallLog "Manifest not found, creating default manifest..." -Level WARNING
        return New-DefaultManifest
    }
    
    try {
        $manifest = Get-Content -Path $Path -Raw | ConvertFrom-Json
        Write-InstallLog "Loaded manifest with $($manifest.categories.Count) categories" -Level SUCCESS
        return $manifest
    }
    catch {
        Write-InstallLog "Failed to parse manifest: $($_.Exception.Message)" -Level ERROR
        throw
    }
}

# Create default manifest structure
function New-DefaultManifest {
    $manifest = @{
        version = "3.0.0"
        last_updated = (Get-Date).ToString("yyyy-MM-dd")
        categories = @{
            reconnaissance = @{
                description = "Information gathering and reconnaissance tools"
                tools = @(
                    @{
                        name = "Nmap"
                        version = "7.94"
                        installer_url = "https://nmap.org/dist/nmap-7.94-setup.exe"
                        installer_type = "exe"
                        silent_args = "/S"
                        verify_command = "nmap --version"
                        dependencies = @("WinPcap")
                        priority = 1
                        category_tags = @("network", "scanner", "essential")
                    },
                    @{
                        name = "Masscan"
                        version = "1.3.2"
                        installer_url = "https://github.com/robertdavidgraham/masscan/releases/download/1.3.2/masscan-1.3.2-win64.zip"
                        installer_type = "portable"
                        install_path = "C:\DARKWIN\Tools\Reconnaissance\Masscan"
                        verify_command = "masscan --version"
                        dependencies = @()
                        priority = 2
                    }
                )
            }
            web_applications = @{
                description = "Web application security testing tools"
                tools = @(
                    @{
                        name = "Burp Suite Professional"
                        version = "2023.12"
                        installer_url = "manual"  # Requires license
                        installer_type = "jar"
                        install_path = "C:\DARKWIN\Tools\Web\BurpSuite"
                        dependencies = @("Java JDK 17")
                        priority = 1
                        requires_license = $true
                    },
                    @{
                        name = "OWASP ZAP"
                        version = "2.14.0"
                        installer_url = "https://github.com/zaproxy/zaproxy/releases/download/v2.14.0/ZAP_2_14_0_windows.exe"
                        installer_type = "exe"
                        silent_args = "/S"
                        verify_command = "zap.bat -version"
                        dependencies = @("Java JRE 11")
                        priority = 1
                    }
                )
            }
            exploitation = @{
                description = "Exploitation frameworks and tools"
                tools = @(
                    @{
                        name = "Metasploit Framework"
                        version = "6.3.0"
                        installer_url = "https://downloads.metasploit.com/data/releases/metasploit-latest-windows-x64-installer.exe"
                        installer_type = "exe"
                        silent_args = "/S /v/qn"
                        verify_command = "msfconsole --version"
                        dependencies = @()
                        priority = 1
                        post_install_script = "configure_metasploit.ps1"
                    }
                )
            }
            password_attacks = @{
                description = "Password cracking and authentication testing"
                tools = @(
                    @{
                        name = "Hashcat"
                        version = "6.2.6"
                        installer_url = "https://hashcat.net/files/hashcat-6.2.6.7z"
                        installer_type = "portable"
                        install_path = "C:\DARKWIN\Tools\Password\Hashcat"
                        verify_command = "hashcat --version"
                        dependencies = @("OpenCL", "CUDA")
                        priority = 1
                    },
                    @{
                        name = "John the Ripper"
                        version = "1.9.0-jumbo-1"
                        installer_url = "https://www.openwall.com/john/k/john-1.9.0-jumbo-1-win64.zip"
                        installer_type = "portable"
                        install_path = "C:\DARKWIN\Tools\Password\JohnTheRipper"
                        verify_command = "john --version"
                        dependencies = @()
                        priority = 1
                    }
                )
            }
        }
        global_settings = @{
            install_root = "C:\DARKWIN\Tools"
            temp_download_path = "C:\DARKWIN\Temp\Downloads"
            verify_signatures = $true
            auto_configure = $true
            add_to_path = $true
        }
    }
    
    return $manifest | ConvertTo-Json -Depth 10
}

# Dependency resolution
function Resolve-ToolDependencies {
    param(
        [object]$Tool,
        [object]$Manifest
    )
    
    $dependencies = @()
    
    if ($Tool.dependencies -and $Tool.dependencies.Count -gt 0) {
        Write-InstallLog "Resolving dependencies for $($Tool.name)..." -Level INFO -Tool $Tool.name
        
        foreach ($dep in $Tool.dependencies) {
            # Search for dependency in manifest
            $depTool = Find-ToolInManifest -ToolName $dep -Manifest $Manifest
            
            if ($depTool) {
                $dependencies += $depTool
                # Recursive dependency resolution
                $dependencies += Resolve-ToolDependencies -Tool $depTool -Manifest $Manifest
            }
            else {
                Write-InstallLog "Dependency not found in manifest: $dep" -Level WARNING -Tool $Tool.name
            }
        }
    }
    
    return $dependencies
}

function Find-ToolInManifest {
    param(
        [string]$ToolName,
        [object]$Manifest
    )
    
    foreach ($category in $Manifest.categories.PSObject.Properties) {
        $tools = $category.Value.tools
        $found = $tools | Where-Object { $_.name -eq $ToolName }
        if ($found) {
            return $found
        }
    }
    
    return $null
}

# Download tool installer
function Get-ToolInstaller {
    param(
        [object]$Tool,
        [string]$DownloadPath
    )
    
    if ($Tool.installer_url -eq "manual") {
        Write-InstallLog "Manual installation required" -Level WARNING -Tool $Tool.name
        return $null
    }
    
    if ($OfflineMode) {
        Write-InstallLog "Offline mode - skipping download" -Level INFO -Tool $Tool.name
        return $null
    }
    
    $fileName = Split-Path $Tool.installer_url -Leaf
    $localPath = Join-Path $DownloadPath $fileName
    
    if (Test-Path $localPath) {
        Write-InstallLog "Installer already downloaded: $fileName" -Level INFO -Tool $Tool.name
        return $local Path
    }
    
    Write-InstallLog "Downloading from: $($Tool.installer_url)" -Level INFO -Tool $Tool.name
    
    try {
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $Tool.installer_url -OutFile $localPath -UseBasicParsing
        $ProgressPreference = 'Continue'
        
        Write-InstallLog "Downloaded successfully: $fileName" -Level SUCCESS -Tool $Tool.name
        return $localPath
    }
    catch {
        Write-InstallLog "Download failed: $($_.Exception.Message)" -Level ERROR -Tool $Tool.name
        return $null
    }
}

# Verify installer signature
function Test-InstallerSignature {
    param(
        [string]$FilePath,
        [object]$Tool
    )
    
    if ($SkipSignatureValidation) {
        return $true
    }
    
    Write-InstallLog "Verifying digital signature..." -Level INFO -Tool $Tool.name
    
    try {
        $signature = Get-AuthenticodeSignature -FilePath $FilePath
        
        if ($signature.Status -eq "Valid") {
            Write-InstallLog "Signature valid: $($signature.SignerCertificate.Subject)" -Level SUCCESS -Tool $Tool.name
            return $true
        }
        else {
            Write-InstallLog "Signature status: $($signature.Status)" -Level WARNING -Tool $Tool.name
            return $false
        }
    }
    catch {
        Write-InstallLog "Signature verification failed: $($_.Exception.Message)" -Level WARNING -Tool $Tool.name
        return $false
    }
}

# Install tool
function Install-SecurityTool {
    param(
        [object]$Tool,
        [string]$InstallerPath
    )
    
    Write-InstallLog "Installing $($Tool.name) v$($Tool.version)..." -Level INFO -Tool $Tool.name
    
    try {
        switch ($Tool.installer_type) {
            "exe" {
                $args = if ($Tool.silent_args) { $Tool.silent_args } else { "/S" }
                $process = Start-Process -FilePath $InstallerPath -ArgumentList $args -Wait -PassThru -NoNewWindow
                
                if ($process.ExitCode -eq 0) {
                    Write-InstallLog "Installation completed successfully" -Level SUCCESS -Tool $Tool.name
                    return $true
                }
                else {
                    Write-InstallLog "Installation failed with exit code: $($process.ExitCode)" -Level ERROR -Tool $Tool.name
                    return $false
                }
            }
            
            "msi" {
                $args = "/i `"$InstallerPath`" /qn /norestart"
                $process = Start-Process -FilePath "msiexec.exe" -ArgumentList $args -Wait -PassThru -NoNewWindow
                
                if ($process.ExitCode -eq 0) {
                    Write-InstallLog "Installation completed successfully" -Level SUCCESS -Tool $Tool.name
                    return $true
                }
                else {
                    Write-InstallLog "Installation failed with exit code: $($process.ExitCode)" -Level ERROR -Tool $Tool.name
                    return $false
                }
            }
            
            "portable" {
                $installPath = $Tool.install_path
                New-Item -ItemType Directory -Path $installPath -Force | Out-Null
                
                if ($InstallerPath -match "\.(zip|7z|rar)$") {
                    # Extract archive
                    $7zipPath = "${env:ProgramFiles}\7-Zip\7z.exe"
                    $extractArgs = @("x", "`"$InstallerPath`"", "-o`"$installPath`"", "-y")
                    Start-Process -FilePath $7zipPath -ArgumentList $extractArgs -Wait -NoNewWindow
                }
                else {
                    Copy-Item -Path $InstallerPath -Destination $installPath -Force
                }
                
                Write-InstallLog "Portable installation completed" -Level SUCCESS -Tool $Tool.name
                return $true
            }
            
            "script" {
                & $InstallerPath
                Write-InstallLog "Script installation completed" -Level SUCCESS -Tool $Tool.name
                return $true
            }
            
            default {
                Write-InstallLog "Unknown installer type: $($Tool.installer_type)" -Level ERROR -Tool $Tool.name
                return $false
            }
        }
    }
    catch {
        Write-InstallLog "Installation exception: $($_.Exception.Message)" -Level ERROR -Tool $Tool.name
        return $false
    }
}

# Post-installation configuration
function Invoke-PostInstallConfiguration {
    param([object]$Tool)
    
    Write-InstallLog "Running post-installation configuration..." -Level INFO -Tool $Tool.name
    
    # Add to system PATH if specified
    if ($Tool.install_path -and $Global:Manifest.global_settings.add_to_path) {
        Add-ToSystemPath -Path $Tool.install_path
    }
    
    # Run post-install script if specified
    if ($Tool.post_install_script) {
        $scriptPath = Join-Path "C:\DARKWIN\Scripts\Installation" $Tool.post_install_script
        if (Test-Path $scriptPath) {
            & $scriptPath -ToolName $Tool.name -InstallPath $Tool.install_path
        }
    }
    
    # Verify installation
    if ($Tool.verify_command) {
        Start-Sleep -Seconds 2
        try {
            $verification = Invoke-Expression $Tool.verify_command 2>$null
            if ($LASTEXITCODE -eq 0 -or $verification) {
                Write-InstallLog "Installation verified successfully" -Level SUCCESS -Tool $Tool.name
                return $true
            }
        }
        catch {
            Write-InstallLog "Verification command failed, but installation may be successful" -Level WARNING -Tool $Tool.name
        }
    }
    
    return $true
}

function Add-ToSystemPath {
    param([string]$Path)
    
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    
    if ($currentPath -notlike "*$Path*") {
        $newPath = "$currentPath;$Path"
        [Environment]::SetEnvironmentVariable("Path", $newPath, "Machine")
        Write-InstallLog "Added to system PATH: $Path" -Level SUCCESS
    }
}

# Parallel installation worker
function Start-ToolInstallation {
    param([object]$Tool)
    
    $Global:InstallationStats.Total++
    
    Write-InstallLog "========================================" -Level INFO
    Write-InstallLog "Processing: $($Tool.name) v$($Tool.version)" -Level INFO -Tool $Tool.name
    
    # Check if already installed
    if ($Tool.verify_command) {
        try {
            $check = Invoke-Expression $Tool.verify_command 2>$null
            if ($LASTEXITCODE -eq 0 -or $check) {
                Write-InstallLog "Already installed - skipping" -Level SUCCESS -Tool $Tool.name
                $Global:InstallationStats.Skipped++
                return
            }
        }
        catch {
            # Not installed, proceed
        }
    }
    
    # Download installer
    $downloadPath = $Global:Manifest.global_settings.temp_download_path
    if (-not (Test-Path $downloadPath)) {
        New-Item -ItemType Directory -Path $downloadPath -Force | Out-Null
    }
    
    $installerPath = Get-ToolInstaller -Tool $Tool -DownloadPath $downloadPath
    
    if (-not $installerPath) {
        Write-InstallLog "Failed to download installer" -Level ERROR -Tool $Tool.name
        $Global:InstallationStats.Failed++
        return
    }
    
    # Verify signature
    if (-not (Test-InstallerSignature -FilePath $installerPath -Tool $Tool)) {
        Write-InstallLog "Signature validation failed - proceeding with caution" -Level WARNING -Tool $Tool.name
    }
    
    # Install
    $installResult = Install-SecurityTool -Tool $Tool -InstallerPath $installerPath
    
    if ($installResult) {
        # Post-installation
        Invoke-PostInstallConfiguration -Tool $Tool
        $Global:InstallationStats.Successful++
    }
    else {
        $Global:InstallationStats.Failed++
    }
}

# Main orchestration
function Start-ToolOrchestration {
    Write-InstallLog "========================================" -Level INFO
    Write-InstallLog "DARKWIN Tool Orchestrator v3.0" -Level INFO
    Write-InstallLog "ToolSet: $ToolSet" -Level INFO
    Write-InstallLog "Max Parallel Jobs: $MaxParallelJobs" -Level INFO
    Write-InstallLog "========================================" -Level INFO
    
    # Load manifest
    $Global:Manifest = Get-ToolsManifest -Path $ToolManifestPath
    
    # Build installation queue
    $installQueue = @()
    
    foreach ($category in $manifest.categories.PSObject.Properties) {
        $tools = $category.Value.tools
        
        foreach ($tool in $tools) {
            # Filter based on toolset
            $shouldInstall = $false
            
            switch ($ToolSet) {
                "Full" { $shouldInstall = $true }
                "Essential" { $shouldInstall = ($tool.priority -eq 1) }
                "Custom" { $shouldInstall = ($CustomTools -contains $tool.name) }
                default { $shouldInstall = ($tool.category_tags -contains $ToolSet.ToLower()) }
            }
            
            if ($shouldInstall) {
                # Add dependencies first
                $deps = Resolve-ToolDependencies -Tool $tool -Manifest $manifest
                foreach ($dep in $deps) {
                    if ($installQueue.name -notcontains $dep.name) {
                        $installQueue += $dep
                    }
                }
                
                # Add tool
                if ($installQueue.name -notcontains $tool.name) {
                    $installQueue += $tool
                }
            }
        }
    }
    
    Write-InstallLog "Installation queue: $($installQueue.Count) tools" -Level INFO
    
    # Execute installations with job throttling
    $jobs = @()
    $completed = 0
    
    foreach ($tool in $installQueue) {
        # Wait if max jobs reached
        while ($jobs.Count -ge $MaxParallelJobs) {
            $jobs = $jobs | Where-Object { $_.State -eq "Running" }
            Start-Sleep -Milliseconds 500
        }
        
        # Start installation job
        $job = Start-Job -ScriptBlock {
            param($ToolObj, $Functions)
            
            # Import functions into job scope
            foreach ($func in $Functions.GetEnumerator()) {
                New-Item -Path "function:$($func.Key)" -Value $func.Value | Out-Null
            }
            
            Start-ToolInstallation -Tool $ToolObj
        } -ArgumentList $tool, (Get-Command -Type Function | ForEach-Object { @{$_.Name = $_.Definition} })
        
        $jobs += $job
        Write-InstallLog "Started installation job for $($tool.name)" -Level INFO
    }
    
    # Wait for all jobs to complete
    Write-InstallLog "Waiting for all installations to complete..." -Level INFO
    $jobs | Wait-Job | Receive-Job
    $jobs | Remove-Job
    
    # Final statistics
    $duration = (Get-Date) - $Global:InstallationStats.StartTime
    
    Write-InstallLog "========================================" -Level SUCCESS
    Write-InstallLog "INSTALLATION COMPLETE" -Level SUCCESS
    Write-InstallLog "Total Tools: $($Global:InstallationStats.Total)" -Level INFO
    Write-InstallLog "Successful: $($Global:InstallationStats.Successful)" -Level SUCCESS
    Write-InstallLog "Failed: $($Global:InstallationStats.Failed)" -Level ERROR
    Write-InstallLog "Skipped: $($Global:InstallationStats.Skipped)" -Level INFO
    Write-InstallLog "Duration: $($duration.ToString('hh\:mm\:ss'))" -Level INFO
    Write-InstallLog "========================================" -Level SUCCESS
}

# Execute
Start-ToolOrchestration
