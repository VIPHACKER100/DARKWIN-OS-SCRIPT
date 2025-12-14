# DARKWIN Troubleshooting Guide

## Common Issues and Solutions

This guide covers common problems encountered when using DARKWIN and their solutions.

---

## Installation Issues

### Issue: ISO Builder Fails with "NTLite Not Found"

**Symptoms:**
- Error message: "NTLite not found at expected path"
- Build process terminates early

**Solution:**
```powershell
# 1. Download and install NTLite
$ntliteUrl = "https://www.ntlite.com/download/"
Start-Process $ntliteUrl

# 2. Verify installation
Test-Path "${env:ProgramFiles(x86)}\NTLite\NTLite.exe"

# 3. Retry ISO build
.\scripts\build_automation\iso_builder_main.ps1 -SourceISO "path\to\windows.iso" -OutputPath "C:\Output"
```

---

### Issue: Tool Installation Fails with "Download Error"

**Symptoms:**
- Tools fail to download
- Network timeout errors
- SSL/TLS errors

**Solution:**
```powershell
# 1. Check internet connectivity
Test-Connection -ComputerName 8.8.8.8 -Count 4

# 2. Configure proxy if needed
$env:HTTP_PROXY = "http://proxy.company.com:8080"
$env:HTTPS_PROXY = "http://proxy.company.com:8080"

# 3. Bypass SSL verification (temporary, for testing only)
[Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}

# 4. Retry installation
.\scripts\installation\tool_orchestrator.ps1 -ToolSet Full
```

---

### Issue: "Access Denied" During Installation

**Symptoms:**
- Permission errors
- Registry access denied
- File system errors

**Solution:**
```powershell
# 1. Ensure running as Administrator
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Please run as Administrator!" -ForegroundColor Red
    exit
}

# 2. Disable UAC temporarily (reboot required)
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Value 0

# 3. Re-enable after installation
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Value 1
```

---

## Tool-Specific Issues

### Issue: Nmap Not Found After Installation

**Symptoms:**
- `nmap` command not recognized
- PATH not updated

**Solution:**
```powershell
# 1. Verify installation
Test-Path "C:\Program Files (x86)\Nmap\nmap.exe"

# 2. Add to PATH manually
$env:Path += ";C:\Program Files (x86)\Nmap"
[Environment]::SetEnvironmentVariable("Path", $env:Path, "Machine")

# 3. Restart terminal and test
nmap --version
```

---

### Issue: Metasploit Database Connection Fails

**Symptoms:**
- `db_status` shows disconnected
- PostgreSQL errors

**Solution:**
```powershell
# 1. Start PostgreSQL service
Start-Service postgresql-x64-14

# 2. Initialize Metasploit database
msfdb init

# 3. Connect to database
msfconsole -q
db_status

# 4. If still failing, reinitialize
msfdb delete
msfdb init
```

---

### Issue: Burp Suite Won't Start

**Symptoms:**
- Java errors
- Application crashes on startup

**Solution:**
```powershell
# 1. Verify Java installation
java -version

# 2. Install correct Java version
winget install Oracle.JDK.17

# 3. Set JAVA_HOME
$env:JAVA_HOME = "C:\Program Files\Java\jdk-17"
[Environment]::SetEnvironmentVariable("JAVA_HOME", $env:JAVA_HOME, "Machine")

# 4. Restart Burp Suite
& "C:\Program Files\BurpSuiteCommunity\BurpSuiteCommunity.exe"
```

---

## Security & Hardening Issues

### Issue: Credential Vault Errors

**Symptoms:**
- "Master key not found"
- Decryption fails
- TPM errors

**Solution:**
```powershell
# 1. Check vault directory
Test-Path "C:\DARKWIN\Secure\CredentialVault"

# 2. Reinitialize vault (WARNING: Deletes existing credentials)
Remove-Item "C:\DARKWIN\Secure\CredentialVault\*" -Recurse -Force

./scripts\security\credential_vault.ps1 -Action Store `
    -Category Test `
    -Name test `
    -Username user `
    -Password (ConvertTo-SecureString "pass" -AsPlainText -Force)

# 3. If TPM issues, disable TPM mode
.\scripts\security\credential_vault.ps1 -Action Store ... (without -UseTPM)
```

---

### Issue: Hardening Script Breaks Network

**Symptoms:**
- No network connectivity after hardening
- Firewall blocks everything
- Network adapters disabled

**Solution:**
```powershell
# 1. Disable firewall temporarily
Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled False

# 2. Remove DARKWIN firewall rules
Remove-NetFirewallRule -DisplayName "DARKWIN_*"

# 3. Re-enable firewall with default rules
Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled True

# 4. Re-run hardening with less aggressive profile
.\scripts\security\hardening_engine.ps1 -Profile Minimal

# 5. Test connectivity
Test-Connection -ComputerName 8.8.8.8
```

---

### Issue: Anti-Forensics Deleted Important Logs

**Symptoms:**
- Needed logs are gone
- Can't recover deleted files

**Solution:**
```powershell
# 1. Check backup directory
Get-ChildItem "C:\DARKWIN\Backups\*" -Recurse

# 2. Restore from Windows Event Log backup (if configured)
wevtutil epl Security C:\Backup\Security.evtx

# 3. Use PreserveEssential flag next time
.\scripts\security\anti_forensics\anti_forensics_toolkit.ps1 `
    -Mode Selective `
    -Targets @("Prefetch") `
    -PreserveEssential
```

---

## Network Issues

### Issue: VPN Won't Connect

**Symptoms:**
- OpenVPN connection fails
- Timeout errors
- Authentication failures

**Solution:**
```powershell
# 1. Test VPN config file
openvpn --config "C:\DARKWIN\Config\vpn\client.ovpn" --verb 4

# 2. Check TAP adapter
Get-NetAdapter | Where-Object {$_.InterfaceDescription -like "*TAP*"}

# 3. Reinstall TAP adapter if missing
& "C:\Program Files\OpenVPN\bin\tapctl.exe" create --name "OpenVPN TAP"

# 4. Test connectivity to VPN server
Test-NetConnection -ComputerName vpn.server.com -Port 1194
```

---

### Issue: TOR Service Won't Start

**Symptoms:**
- TOR process crashes
- Port 9050 already in use

**Solution:**
```powershell
# 1. Check if port is in use
Get-NetTCPConnection -LocalPort 9050

# 2. Kill conflicting process
Get-Process | Where-Object {$_.ProcessName -eq "tor"} | Stop-Process -Force

# 3. Start TOR manually
& "C:\Program Files\Tor\tor.exe" --SocksPort 9050

# 4. Test TOR connection
Test-NetConnection -ComputerName 127.0.0.1 -Port 9050
```

---

### Issue: Proxy Configuration Breaks Internet

**Symptoms:**
- Can't access websites
- Browser shows proxy errors
- DNS resolution fails

**Solution:**
```powershell
# 1. Disable proxy
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" `
    -Name ProxyEnable -Value 0

# 2. Clear proxy settings
Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" `
    -Name ProxyServer -ErrorAction SilentlyContinue

# 3. Test connectivity
Test-Connection google.com

# 4. Reconfigure proxy correctly
.\scripts\networking\network_orchestrator.ps1 -Action ConfigureProxy `
    -ProxyChain @("http://valid-proxy:8080")
```

---

## Performance Issues

### Issue: System Running Slow After Installation

**Symptoms:**
- High CPU usage
- High memory usage
- Disk I/O bottleneck

**Solution:**
```powershell
# 1. Check resource usage
Get-Process | Sort-Object CPU -Descending | Select-Object -First 10
Get-Process | Sort-Object WorkingSet -Descending | Select-Object -First 10

# 2. Disable unnecessary services
Get-Service | Where-Object {$_.Status -eq "Running"} | Select-Object Name, DisplayName

# 3. Stop resource-intensive tools
Get-Process | Where-Object {$_.ProcessName -in @("metasploit", "burpsuite", "wireshark")} | Stop-Process

# 4. Increase virtual memory
# System Properties > Advanced > Performance Settings > Advanced > Virtual Memory
```

---

### Issue: Disk Space Running Low

**Symptoms:**
- Low disk space warnings
- Installation failures
- Tool cache filling up

**Solution:**
```powershell
# 1. Check disk usage
Get-PSDrive C | Select-Object Used, Free

# 2. Clean temp downloads
Remove-Item "C:\DARKWIN\Temp\Downloads\*" -Recurse -Force

# 3. Clean old logs
Get-ChildItem "C:\DARKWIN\Logs\" -Recurse | 
    Where-Object {$_.LastWriteTime -lt (Get-Date).AddDays(-30)} | 
    Remove-Item -Force

# 4. Run disk cleanup
cleanmgr /d C:

# 5. Move tools to different drive
Move-Item "C:\DARKWIN\Tools" "D:\DARKWIN\Tools"
```

---

## Update Issues

### Issue: Update Manager Fails

**Symptoms:**
- Update detection fails
- Download errors
- Installation hangs

**Solution:**
```powershell
# 1. Check update logs
Get-Content "C:\DARKWIN\Logs\Updates\update_*.log" -Tail 50

# 2. Manual update check
.\scripts\maintenance\update_manager_advanced.ps1 -Mode Check

# 3. Clear update cache
Remove-Item "C:\DARKWIN\Temp\Updates\*" -Recurse -Force

# 4. Rollback if needed
.\scripts\maintenance\update_manager_advanced.ps1 -Mode Rollback -ToolName "nmap"
```

---

## Validation Failures

### Issue: System Validator Reports Failures

**Symptoms:**
- Validation pass rate below 80%
- Multiple test failures
- Configuration issues

**Solution:**
```powershell
# 1. Run comprehensive validation
.\scripts\installation\system_validator.ps1 -ValidationLevel Comprehensive -GenerateReport

# 2. Review report
Start-Process "C:\DARKWIN\Reports\Validation_Report_*.html"

# 3. Fix specific issues based on report

# 4. Re-run validation
.\scripts\installation\system_validator.ps1 -ValidationLevel Standard
```

---

## Emergency Recovery

### Issue: System Unusable After Configuration

**Symptoms:**
- Can't log in
- Network completely broken
- System crashes

**Solution:**

**Option 1: Safe Mode**
```
1. Boot into Safe Mode (F8 during startup)
2. Run: .\scripts\security\hardening_engine.ps1 -Profile Minimal
3. Reboot normally
```

**Option 2: System Restore**
```
1. Boot to Recovery Environment
2. Choose "System Restore"
3. Select restore point before DARKWIN installation
4. Complete restore process
```

**Option 3: Clean Reinstall**
```
1. Backup important data
2. Reinstall Windows
3. Reinstall DARKWIN with less aggressive settings
```

---

## Getting Help

### Before Asking for Help

1. **Check Logs**
   ```powershell
   Get-ChildItem "C:\DARKWIN\Logs\" -Recurse | Sort-Object LastWriteTime -Descending | Select-Object -First 5
   ```

2. **Run Validation**
   ```powershell
   .\scripts\installation\system_validator.ps1 -GenerateReport
   ```

3. **Check System Info**
   ```powershell
   systeminfo
   Get-ComputerInfo | Select-Object OsName, OsVersion, OsBuildNumber, OsArchitecture
   ```

### Where to Get Help

- **Documentation**: `C:\DARKWIN\documentation\`
- **Community Forum**: https://forum.darkwin.io
- **GitHub Issues**: https://github.com/darkwin/darkwin-os/issues
- **Discord**: https://discord.gg/darkwin
- **Email Support**: viphacker.100.org@gmail.com

### Information to Include

When requesting help, provide:
- DARKWIN version
- Windows version
- Error messages (full text)
- Relevant log files
- Validation report
- Steps to reproduce

---

**Document Version**: 1.0  
**Last Updated**: December 2024
