# DARKWIN Installation & Setup Guide

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Installation Methods](#installation-methods)
3. [Post-Installation Configuration](#post-installation-configuration)
4. [Tool Verification](#tool-verification)
5. [Security Hardening](#security-hardening)
6. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### Hardware Requirements
- **CPU**: 4+ cores(8+ recommended)
- **RAM**: 16 GB minimum (32 GB recommended)
- **Storage**: 256 GB SSD minimum (512 GB recommended)
- **Network**: Ethernet adapter + WiFi (for wireless testing)

### Software Requirements
- Windows 10 Pro/Enterprise (21H2 or later)
- OR Windows 11 Pro/Enterprise
- Administrator privileges
- Internet connection (for initial download)

### Optional Hardware
- TPM 2.0 module (for Credential Guard)
- Compatible WiFi adapter (for wireless testing)
- Hardware security key (YubiKey, etc.)

---

## Installation Methods

### Method 1: Custom ISO Installation (Recommended for New Systems)

#### Step 1: Build Custom ISO

```powershell
# Clone DARKWIN repository
git clone https://github.com/darkwin/darkwin-os.git C:\DARKWIN_Build
cd C:\DARKWIN_Build

# Download Windows 10/11 ISO from Microsoft
# Place it in C:\DARKWIN_Build\ISO\

# Run ISO builder
.\scripts\build_automation\iso_builder_main.ps1 `
    -SourceISO "C:\DARKWIN_Build\ISO\Win11_Pro.iso" `
    -OutputPath "C:\DARKWIN_Build\Output" `
    -Edition Professional `
    -ToolSet Full
```

#### Step 2: Create Bootable Media

```powershell
# Create bootable USB (minimum 16 GB)
.\scripts\build_automation\usb_creator.ps1 `
    -IsoPath "C:\DARKWIN_Build\Output\DARKWIN_v3.0.0_Professional_*.iso" `
    -UsbDrive "E:"
```

#### Step 3: Install Windows
1. Boot from USB drive
2. Select language and keyboard
3. Click "Install Now"
4. Enter product key or skip
5. Select "DARKWIN Professional Edition"
6. Accept license terms
7. Choose "Custom: Install Windows only"
8. Select drive and begin installation
9. Complete Out-of-Box Experience (OOBE)

#### Step 4: First Boot
```powershell
# DARKWIN First Run script executes automatically
# Or manually run:
C:\DARKWIN\Scripts\DARKWIN_FirstRun.ps1
```

---

### Method 2: Overlay Installation (Existing Windows)

#### Step 1: System Preparation

```powershell
# Check Windows version
winver

# Update Windows
Install-Module PSWindowsUpdate -Force
Get-WindowsUpdate
Install-WindowsUpdate -AcceptAll -AutoReboot

# Enable required Windows features
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -NoRestart
```

#### Step 2: Clone DARKWIN

```powershell
# Install Git if not present
winget install Git.Git

# Clone repository
git clone https://github.com/darkwin/darkwin-os.git C:\DARKWIN
cd C:\DARKWIN
```

#### Step 3: Run Installation

```powershell
# Set execution policy
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force

# Install all tools (Full ToolSet)
.\scripts\installation\tool_orchestrator.ps1 -ToolSet Full -MaxParallelJobs 4

# OR install specific categories
.\scripts\installation\tool_orchestrator.ps1 -ToolSet Web -MaxParallelJobs 2
```

---

### Method 3: Virtual Machine Deployment

#### VMware Workstation/Player

```powershell
# Automated VM creation
.\scripts\build_automation\vm_provisioner_complete.ps1 `
    -Platform VMware `
    -VMName "DARKWIN-Lab-01" `
    -CPUCores 8 `
    -MemoryGB 32 `
    -DiskSizeGB 500 `
    -NetworkAdapter "NAT" `
    -ISOPath "C:\DARKWIN_Build\Output\DARKWIN_v3.0.0_Professional.iso"
```

#### VirtualBox

```powershell
.\scripts\build_automation\vm_provisioner_complete.ps1 `
    -Platform VirtualBox `
    -VMName "DARKWIN-Lab-01" `
    -CPUCores 8 `
    -MemoryGB 32 `
    -DiskSizeGB 500 `
    -ISOPath "C:\DARKWIN_Build\Output\DARKWIN_v3.0.0_Professional.iso"
```

#### Hyper-V

```powershell
# Enable Hyper-V
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V -All

# Create VM
.\scripts\build_automation\vm_provisioner_complete.ps1 `
    -Platform HyperV `
    -VMName "DARKWIN-Lab-01" `
    -CPUCores 8 `
    -MemoryGB 32 `
    -DiskSizeGB 500 `
    -Generation 2 `
    -ISOPath "C:\DARKWIN_Build\Output\DARKWIN_v3.0.0_Professional.iso"
```

---

## Post-Installation Configuration

### 1. Initialize Credential Vault

```powershell
# Create master vault
.\scripts\security\credential_vault.ps1 -Action Store `
    -Category System `
    -Name "Master_Admin" `
    -Username $env:USERNAME `
    -Password (Read-Host -AsSecureString "Enter password") `
    -UseTPM
```

### 2. Configure Network Settings

```powershell
# VPN setup
.\scripts\networking\tunnel_setup\configure_openvpn.ps1 `
    -ConfigFile "C:\DARKWIN\Config\vpn\lab.ovpn"

# Proxy chains
.\scripts\networking\proxy_chains\setup_proxy_chain.ps1 `
    -ProxyList @("socks5://127.0.0.1:9050", "http://proxy.example.com:8080")
```

### 3. Tool Configuration

```powershell
# Verify tool installation
.\scripts\installation\system_validator.ps1

# Configure Metasploit database
.\scripts\installation\configure_metasploit.ps1

# Update tool database
.\scripts\maintenance\update_manager_advanced.ps1 -Mode Check
```

### 4. Apply Security Hardening

```powershell
# Apply CIS Benchmark Level 1
.\scripts\security\hardening_engine.ps1 `
    -Profile Balanced `
    -ComplianceFramework CIS `
    -GenerateReport

# Review hardening report
Start-Process "C:\DARKWIN\Reports\Hardening_Report_*.html"
```

### 5. Environment Setup

```powershell
# Add DARKWIN tools to PATH
$env:Path += ";C:\DARKWIN\Tools\bin"
[Environment]::SetEnvironmentVariable("Path", $env:Path, "Machine")

# Create desktop shortcuts
.\scripts\customization\create_shortcuts.ps1

# Set custom theme
.\scripts\customization\apply_theme.ps1 -Theme "Matrix_Dark"
```

---

## Tool Verification

### Check Tool Installation Status

```powershell
# List all installed tools
.\scripts\installation\tool_orchestrator.ps1 -Mode List

# Verify specific tools
nmap --version
metasploit --version
hashcat --version
burpsuite --version
```

### Test Tool Functionality

```powershell
# Network scanning test
nmap -sV localhost

# Web proxy test
zap.bat -version

# Password cracking test
hashcat -benchmark
```

---

## Security Hardening

### Audit Current Security Posture

```powershell
# Run security audit
.\scripts\security\hardening_engine.ps1 -AuditOnly -GenerateReport
```

### Apply Hardening Profiles

```powershell
# Paranoid (High Security)
.\scripts\security\hardening_engine.ps1 -Profile Paranoid -ComplianceFramework STIG

# Balanced (Recommended)
.\scripts\security\hardening_engine.ps1 -Profile Balanced -ComplianceFramework CIS

# Minimal (Low Impact)
.\scripts\security\hardening_engine.ps1 -Profile Minimal -ComplianceFramework NIST
```

### Enable Additional Security Features

```powershell
# Enable Credential Guard (Windows 10/11 Enterprise)
.\scripts\security\enable_credential_guard.ps1

# Enable BitLocker
Enable-BitLocker -MountPoint "C:" -EncryptionMethod XtsAes256 -UsedSpaceOnly

# Configure Windows Defender exclusions for tools
.\scripts\security\configure_defender_exclusions.ps1
```

---

## Troubleshooting

### Common Issues

#### Issue: Tool installation fails

**Solution:**
```powershell
# Check logs
Get-Content "C:\DARKWIN\Logs\Installation\tool_installation_*.log" -Tail 50

# Retry with verbose logging
.\scripts\installation\tool_orchestrator.ps1 -ToolName "Nmap" -Verbose

# Manual installation
Invoke-WebRequest -Uri "https://nmap.org/dist/nmap-7.94-setup.exe" -OutFile "nmap-setup.exe"
.\nmap-setup.exe /S
```

#### Issue: Credential vault errors

**Solution:**
```powershell
# Re-initialize vault
Remove-Item "C:\DARKWIN\Secure\CredentialVault\*" -Recurse -Force
.\scripts\security\credential_vault.ps1 -Action Initialize
```

#### Issue: Network connectivity problems

**Solution:**
```powershell
# Reset network stack
netsh winsock reset  
netsh int ip reset
ipconfig /flushdns
ipconfig /renew

# Check firewall
Get-NetFirewallProfile
Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled True
```

#### Issue: Windows Defender blocks tools

**Solution:**
```powershell
# Add DARKWIN directory to exclusions
Add-MpPreference -ExclusionPath "C:\DARKWIN"
Add-MpPreference -ExclusionProcess "metasploit.exe","burpsuite.exe"

# Temporarily disable real-time protection (NOT RECOMMENDED for production)
Set-MpPreference -DisableRealtimeMonitoring $true
```

### Log Locations

- Installation Logs: `C:\DARKWIN\Logs\Installation\`
- Update Logs: `C:\DARKWIN\Logs\Updates\`
- Security Logs: `C:\DARKWIN\Logs\Security\`
- Credential Vault Logs: `C:\DARKWIN\Logs\CredentialVault\`

### Getting Help

- Check documentation: `C:\DARKWIN\documentation\`
- View tool-specific help: `<tool-name> --help` or `-h`
- Community forum: https://forum.darkwin.io
- GitHub issues: https://github.com/darkwin/darkwin-os/issues
- Email support: viphacker.100.org@gmail.com

---

## Next Steps

1. **Complete Tool Configuration**
   ```powershell
   .\scripts\installation\post_install_config.ps1
   ```

2. **Set Up Lab Environment**
   ```powershell
   .\scripts\lab_setup\create_vulnerable_targets.ps1
   ```

3. **Schedule Automated Updates**
   ```powershell
   .\scripts\maintenance\update_manager_advanced.ps1 -Mode Schedule
   ```

4. **Read User Guide**
   - [Quick Start Guide](./documentation/user_guides/quick_start_guide.md)
   - [Penetration Testing Methodology](./documentation/user_guides/methodology_guides/)

---

**Installation Support**: viphacker.100.org@gmail.com  
**Website**: https://darkwin.free.nf  
**Documentation**: https://darkwin-os.vercel.app
