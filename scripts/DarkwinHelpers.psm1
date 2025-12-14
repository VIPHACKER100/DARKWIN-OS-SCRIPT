# DARKWIN Quick Setup Scripts
# Collection of helper scripts for common tasks

# Function to source all helper functions
function Import-DarkwinHelpers {
    Write-Host "Loading DARKWIN helper functions..." -ForegroundColor Cyan
}

# Quick tool installation
function Install-DarkwinTools {
    param(
        [ValidateSet("Essential", "Full", "Web", "Network", "Password", "Wireless")]
        [string]$ToolSet = "Essential"
    )
    
    & "C:\DARKWIN\scripts\installation\tool_orchestrator.ps1" -ToolSet $ToolSet
}

# Quick security hardening
function Enable-DarkwinSecurity {
    param(
        [ValidateSet("Paranoid", "Balanced", "Minimal")]
        [string]$Profile = "Balanced"
    )
    
    & "C:\DARKWIN\scripts\security\hardening_engine.ps1" -Profile $Profile -ComplianceFramework CIS -GenerateReport
}

# Quick validation
function Test-DarkwinInstallation {
    param(
        [ValidateSet("Quick", "Standard", "Comprehensive")]
        [string]$Level = "Standard"
    )
    
    & "C:\DARKWIN\scripts\installation\system_validator.ps1" -ValidationLevel $Level -GenerateReport
}

# Quick updates
function Update-DarkwinTools {
    param([switch]$AutoApprove)
    
    if ($AutoApprove) {
        & "C:\DARKWIN\scripts\maintenance\update_manager_advanced.ps1" -Mode Update -AutoApprove
    }
    else {
        & "C:\DARKWIN\scripts\maintenance\update_manager_advanced.ps1" -Mode Check
    }
}

# Credential management
function Add-DarkwinCredential {
    param(
        [Parameter(Mandatory)]
        [string]$Name,
        
        [Parameter(Mandatory)]
        [string]$Category,
        
        [Parameter(Mandatory)]
        [string]$Username,
        
        [Parameter(Mandatory)]
        [SecureString]$Password,
        
        [switch]$UseTPM
    )
    
    $params = @{
        Action   = "Store"
        Category = $Category
        Name     = $Name
        Username = $Username
        Password = $Password
    }
    
    if ($UseTPM) { $params.UseTPM = $true }
    
    & "C:\DARKWIN\scripts\security\credential_vault.ps1" @params
}

function Get-DarkwinCredential {
    param(
        [Parameter(Mandatory)]
        [string]$Name,
        
        [Parameter(Mandatory)]
        [string]$Category
    )
    
    & "C:\DARKWIN\scripts\security\credential_vault.ps1" -Action Retrieve -Category $Category -Name $Name
}

# Network setup
function Connect-DarkwinVPN {
    param(
        [Parameter(Mandatory)]
        [string]$ConfigFile,
        
        [switch]$EnableKillSwitch
    )
    
    $params = @{
        Action    = "SetupVPN"
        VPNConfig = $ConfigFile
    }
    
    if ($EnableKillSwitch) { $params.EnableKillSwitch = $true }
    
    & "C:\DARKWIN\scripts\networking\network_orchestrator.ps1" @params
}

function Enable-DarkwinTOR {
    & "C:\DARKWIN\scripts\networking\network_orchestrator.ps1" -Action EnableTOR
}

# Evidence cleanup
function Clear-DarkwinEvidence {
    param(
        [ValidateSet("CleanupAll", "Selective", "Emergency")]
        [string]$Mode = "Selective",
        
        [string[]]$Targets = @("EventLogs", "PowerShellHistory", "RecentDocs"),
        
        [switch]$SecureErase
    )
    
    $params = @{
        Mode = $Mode
    }
    
    if ($Mode -eq "Selective") { $params.Targets = $Targets }
    if ($SecureErase) { $params.SecureErase = $true }
    
    & "C:\DARKWIN\scripts\security\anti_forensics\anti_forensics_toolkit.ps1" @params
}

# Quick nmap scan
function Invoke-QuickScan {
    param(
        [Parameter(Mandatory)]
        [string]$Target,
        
        [ValidateSet("Quick", "Full", "Stealth")]
        [string]$ScanType = "Quick"
    )
    
    switch ($ScanType) {
        "Quick" { nmap -sV -T4 $Target }
        "Full" { nmap -sS -sV -O -p- -T4 $Target }
        "Stealth" { nmap -sS -f -T2 $Target }
    }
}

# Quick web scan
function Invoke-WebScan {
    param(
        [Parameter(Mandatory)]
        [string]$Url,
        
        [string]$Wordlist = "C:\DARKWIN\Wordlists\common.txt"
    )
    
    ffuf -u "$Url/FUZZ" -w $Wordlist
}

# Display DARKWIN status
function Get-DarkwinStatus {
    Write-Host "`n═══ DARKWIN Platform Status ═══`n" -ForegroundColor Green
    
    # Check services
    Write-Host "System Information:" -ForegroundColor Cyan
    Write-Host "  OS: $(Get-WmiObject Win32_OperatingSystem | Select-Object -ExpandProperty Caption)"
    Write-Host "  User: $env:USERNAME"
    Write-Host "  Home: $env:DARKWIN_HOME"
    
    # Check network
    Write-Host "`nNetwork Status:" -ForegroundColor Cyan
    $adapters = Get-NetAdapter | Where-Object { $_.Status -eq "Up" }
    Write-Host "  Active Adapters: $($adapters.Count)"
    
    # Check installed tools (sample)
    Write-Host "`nEssential Tools:" -ForegroundColor Cyan
    $tools = @("nmap", "python", "git", "msfconsole")
    foreach ($tool in $tools) {
        $found = Get-Command $tool -ErrorAction SilentlyContinue
        if ($found) {
            Write-Host "  ✓ $tool" -ForegroundColor Green
        }
        else {
            Write-Host "  ✗ $tool" -ForegroundColor Red
        }
    }
    
    Write-Host ""
}

# Export functions for use
Export-ModuleMember -Function @(
    'Install-DarkwinTools',
    'Enable-DarkwinSecurity',
    'Test-DarkwinInstallation',
    'Update-DarkwinTools',
    'Add-DarkwinCredential',
    'Get-DarkwinCredential',
    'Connect-DarkwinVPN',
    'Enable-DarkwinTOR',
    'Clear-DarkwinEvidence',
    'Invoke-QuickScan',
    'Invoke-WebScan',
    'Get-DarkwinStatus'
)

# Auto-load message
Write-Host "DARKWIN Helper Functions Loaded!" -ForegroundColor Green
Write-Host "Available commands: Get-Command -Module DarkwinHelpers" -ForegroundColor Cyan
