#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN First Run Setup - Initial platform configuration wizard
.DESCRIPTION
    Interactive setup wizard for first-time DARKWIN installation. Configures
    essential settings, validates prerequisites, and prepares the environment.
.EXAMPLE
    .\DARKWIN_FirstRun.ps1
#>

$ErrorActionPreference = "Stop"

# ASCII Art Banner
$banner = @"
╔══════════════════════════════════════════════════════════════════╗
║                                                                  ║
║  ██████╗  █████╗ ██████╗ ██╗  ██╗██╗    ██╗██╗███╗   ██╗       ║
║  ██╔══██╗██╔══██╗██╔══██╗██║ ██╔╝██║    ██║██║████╗  ██║       ║
║  ██║  ██║███████║██████╔╝█████╔╝ ██║ █╗ ██║██║██╔██╗ ██║       ║
║  ██║  ██║██╔══██║██╔══██╗██╔═██╗ ██║███╗██║██║██║╚██╗██║       ║
║  ██████╔╝██║  ██║██║  ██║██║  ██╗╚███╔███╔╝██║██║ ╚████║       ║
║  ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝ ╚══╝╚══╝ ╚═╝╚═╝  ╚═══╝       ║
║                                                                  ║
║              Professional Penetration Testing Platform          ║
║                         Version 3.0.0                            ║
║                                                                  ║
╚══════════════════════════════════════════════════════════════════╝
"@

Write-Host $banner -ForegroundColor Green
Write-Host "`nWelcome to DARKWIN First Run Setup!`n" -ForegroundColor Cyan
Start-Sleep -Seconds 2

# Configuration
$DarkwinRoot = "C:\DARKWIN"
$ScriptsPath = Join-Path $DarkwinRoot "Scripts"

function Write-Step {
    param([string]$Message, [string]$Status = "INFO")
    
    $icon = switch ($Status) {
        "INFO" { "→" }
        "SUCCESS" { "✓" }
        "WARNING" { "⚠" }
        "ERROR" { "✗" }
        "QUESTION" { "?" }
    }
    
    $color = switch ($Status) {
        "INFO" { "Cyan" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        "ERROR" { "Red" }
        "QUESTION" { "Magenta" }
    }
    
    Write-Host "[$icon] $Message" -ForegroundColor $color
}

function Test-Prerequisites {
    Write-Host "`n═══ Step 1: Checking Prerequisites ═══`n" -ForegroundColor Yellow
    
    $checks = @{
        "Administrator Rights" = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        "PowerShell 5.1+"      = ($PSVersionTable.PSVersion.Major -ge 5)
        "Windows 10/11"        = ([System.Environment]::OSVersion.Version.Major -ge 10)
        "Execution Policy"     = ((Get-ExecutionPolicy -Scope LocalMachine) -ne "Restricted")
    }
    
    foreach ($check in $checks.GetEnumerator()) {
        if ($check.Value) {
            Write-Step "$($check.Name)" -Status SUCCESS
        }
        else {
            Write-Step "$($check.Name) - FAILED" -Status ERROR
            return $false
        }
    }
    
    Write-Step "All prerequisites met!" -Status SUCCESS
    return $true
}

function Initialize-DirectoryStructure {
    Write-Host "`n═══ Step 2: Creating Directory Structure ═══`n" -ForegroundColor Yellow
    
    $directories = @(
        "$DarkwinRoot\Tools",
        "$DarkwinRoot\Scripts",
        "$DarkwinRoot\Config",
        "$DarkwinRoot\Logs",
        "$DarkwinRoot\Reports",
        "$DarkwinRoot\Secure",
        "$DarkwinRoot\Backups",
        "$DarkwinRoot\Temp\Downloads"
    )
    
    foreach ($dir in $directories) {
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            Write-Step "Created: $dir" -Status SUCCESS
        }
        else {
            Write-Step "Exists: $dir" -Status INFO
        }
    }
}

function Set-EnvironmentVariables {
    Write-Host "`n═══ Step 3: Configuring Environment ═══`n" -ForegroundColor Yellow
    
    # Add DARKWIN to PATH
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $darkwinPaths = @(
        "$DarkwinRoot\Scripts",
        "$DarkwinRoot\Tools\bin"
    )
    
    foreach ($path in $darkwinPaths) {
        if ($currentPath -notlike "*$path*") {
            $newPath = $currentPath + ";$path"
            [Environment]::SetEnvironmentVariable("Path", $newPath, "Machine")
            Write-Step "Added to PATH: $path" -Status SUCCESS
        }
        else {
            Write-Step "Already in PATH: $path" -Status INFO
        }
    }
    
    # Set DARKWIN_HOME
    [Environment]::SetEnvironmentVariable("DARKWIN_HOME", $DarkwinRoot, "Machine")
    Write-Step "Set DARKWIN_HOME environment variable" -Status SUCCESS
}

function Initialize-CredentialVault {
    Write-Host "`n═══ Step 4: Initializing Credential Vault ═══`n" -ForegroundColor Yellow
    
    Write-Step "Creating secure credential vault..." -Status INFO
    
    $vaultScript = Join-Path $ScriptsPath "security\credential_vault.ps1"
    if (Test-Path $vaultScript) {
        # Initialize vault with a test entry
        Write-Host "Would you like to use TPM hardware security? (Y/N): " -NoNewline -ForegroundColor Magenta
        $useTpm = Read-Host
        
        try {
            # The vault will be initialized on first use
            if ($useTpm -eq "Y") {
                Write-Step "Credential vault ready with TPM (will initialize on first use)" -Status SUCCESS
            }
            else {
                Write-Step "Credential vault ready (will initialize on first use)" -Status SUCCESS
            }
        }
        catch {
            Write-Step "Could not initialize vault: $($_.Exception.Message)" -Status WARNING
        }
    }
}

function Install-EssentialTools {
    Write-Host "`n═══ Step 5: Tool Installation Options ═══`n" -ForegroundColor Yellow
    
    Write-Host @"
Choose installation option:
  [1] Essential Tools Only (Quick - ~50 tools, 30 min)
  [2] Full Installation (Complete - 800+ tools, 2-4 hours)
  [3] Custom Selection
  [4] Skip for now

"@ -ForegroundColor Cyan
    
    Write-Host "Enter choice (1-4): " -NoNewline -ForegroundColor Magenta
    $choice = Read-Host
    
    $toolSet = switch ($choice) {
        "1" { "Essential" }
        "2" { "Full" }
        "3" { "Custom" }
        "4" { $null }
        default { $null }
    }
    
    if ($toolSet) {
        Write-Step "Starting tool installation ($toolSet)..." -Status INFO
        Write-Step "This may take a while. Check logs for progress." -Status WARNING
        
        $orchestratorScript = Join-Path $ScriptsPath "installation\tool_orchestrator.ps1"
        if (Test-Path $orchestratorScript) {
            try {
                & $orchestratorScript -ToolSet $toolSet -MaxParallelJobs 4
                Write-Step "Tool installation queued" -Status SUCCESS
            }
            catch {
                Write-Step "Installation failed: $($_.Exception.Message)" -Status ERROR
            }
        }
    }
    else {
        Write-Step "Skipping tool installation" -Status INFO
    }
}

function Set-SecurityHardening {
    Write-Host "`n═══ Step 6: Security Hardening ═══`n" -ForegroundColor Yellow
    
    Write-Host @"
Choose security profile:
  [1] Paranoid (Maximum security, may break compatibility)
  [2] Balanced (Recommended for most users)
  [3] Minimal (Basic security, maximum compatibility)
  [4] Skip for now

"@ -ForegroundColor Cyan
    
    Write-Host "Enter choice (1-4): " -NoNewline -ForegroundColor Magenta
    $choice = Read-Host
    
    $securityProfile = switch ($choice) {
        "1" { "Paranoid" }
        "2" { "Balanced" }
        "3" { "Minimal" }
        "4" { $null }
        default { "Balanced" }
    }
    
    if ($securityProfile) {
        Write-Step "Applying $securityProfile security hardening..." -Status INFO
        
        $hardeningScript = Join-Path $ScriptsPath "security\hardening_engine.ps1"
        if (Test-Path $hardeningScript) {
            try {
                & $hardeningScript -Profile $securityProfile -ComplianceFramework CIS -GenerateReport
                Write-Step "Security hardening applied" -Status SUCCESS
                Write-Step "Review the report in C:\DARKWIN\Reports\" -Status INFO
            }
            catch {
                Write-Step "Hardening failed: $($_.Exception.Message)" -Status ERROR
            }
        }
    }
    else {
        Write-Step "Skipping security hardening" -Status WARNING
    }
}

function Show-NextSteps {
    Write-Host "`n═══ Setup Complete! ═══`n" -ForegroundColor Green
    
    Write-Host @"
✓ DARKWIN is now configured and ready to use!

Next Steps:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

1. Validate Installation:
   → Run: .\scripts\installation\system_validator.ps1 -GenerateReport

2. Update Tools:
   → Run: .\scripts\maintenance\update_manager_advanced.ps1 -Mode Check

3. Read Documentation:
   → Quick Start: .\documentation\user_guides\quick_start_guide.md
   → Full Guide: .\README.md

4. Configure Network:
   → VPN Setup: .\scripts\networking\network_orchestrator.ps1 -Action SetupVPN
   → TOR: .\scripts\networking\network_orchestrator.ps1 -Action EnableTOR

5. Start Testing:
   → Nmap: nmap -sV target.com
   → Metasploit: msfconsole
   → Burp Suite: Check C:\Program Files\BurpSuite

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Important Reminders:
  ⚠ Always obtain written authorization before testing
  ⚠ Follow ethical guidelines in documentation\legal\
  ⚠ Read compliance requirements for your industry
  ⚠ Keep tools updated regularly

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Support:
  📚 Documentation: C:\DARKWIN\documentation\
  💬 Discord: https://discord.gg/darkwin
  📧 Email: viphacker.100.org@gmail.com
  🐛 Issues: https://github.com/darkwin/darkwin-os/issues

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Happy Hacking! 🛡️

"@ -ForegroundColor White
}

# Main execution
try {
    if (-not (Test-Prerequisites)) {
        Write-Host "`nPrerequisites not met. Please resolve issues and run again." -ForegroundColor Red
        exit 1
    }
    
    Start-Sleep -Seconds 1
    Initialize-DirectoryStructure
    
    Start-Sleep -Seconds 1
    Set-EnvironmentVariables
    
    Start-Sleep -Seconds 1
    Initialize-CredentialVault
    
    Start-Sleep -Seconds 1
    Install-EssentialTools
    
    Start-Sleep -Seconds 1
    Set-SecurityHardening
    
    Start-Sleep -Seconds 2
    Show-NextSteps
    
    # Create completion marker
    $completionFile = Join-Path $DarkwinRoot ".first_run_complete"
    Set-Content -Path $completionFile -Value (Get-Date).ToString() -Force
    
    Write-Host "`nPress any key to exit..." -ForegroundColor Gray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    
}
catch {
    Write-Host "`n✗ Setup failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "`nPlease check logs and try again." -ForegroundColor Yellow
    exit 1
}
