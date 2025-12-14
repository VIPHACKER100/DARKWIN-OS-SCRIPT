# 🛡️ DARKWIN v3.0 - Professional Penetration Testing Platform

<p align="center">
  <img src="assets/darkwin_logo.png" alt="DARKWIN Logo" width="400"/>
</p>

<p align="center">
  <strong>Enterprise-Grade Windows-Based Cybersecurity Testing Environment</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Windows%2010/11-blue"/>
  <img src="https://img.shields.io/badge/Tools-800%2B-green"/>
  <img src="https://img.shields.io/badge/License-Proprietary-red"/>
  <img src="https://img.shields.io/badge/Version-3.0.0-orange"/>
</p>

---

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [System Requirements](#system-requirements)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Tool Categories](#tool-categories)
- [Security Framework](#security-framework)
- [Documentation](#documentation)
- [Legal & Compliance](#legal--compliance)
- [Support](#support)

---

## 🎯 Overview

**DARKWIN** is a comprehensive, enterprise-grade penetration testing and cybersecurity platform built on Windows 10/11 Pro/Enterprise. Designed for security professionals, red team operators, penetration testers, and ethical hackers, DARKWIN provides a hardened, pre-configured environment with 800+ integrated security tools.

### Key Highlights

- ✅ **800+ Pre-Installed Security Tools** - Categorized and optimized
- ✅ **1500+ Shells & Payloads** - Reverse, bind, staged, fileless
- ✅ **Matrix-Themed Professional UI** - Dark theme with custom branding  
- ✅ **Integrated Development Environment** - Python, PowerShell, C#, Go, Rust
- ✅ **Advanced Security Hardening** - STIG, CIS, NIST compliant
- ✅ **Anti-Forensics Capabilities** - Evidence cleanup and stealth operations
- ✅ **AI-Powered Command Assistant** - GPT-integrated terminal
- ✅ **Secure Credential Vault** - AES-256 encrypted with TPM support
- ✅ **Automated Updates** - Version control and rollback system

---

## 🚀 Features

### Core Capabilities

#### 🔧 Build Automation
- **Automated ISO Builder** - NTLite integration for Windows customization
- **Tool Orchestrator** - Parallel installation with dependency management
- **Silent Deployment** - Unattended installation for enterprise rollout
- **VM Provisioning** - VMware, VirtualBox, Hyper-V templates

#### 🔒 Security Framework
- **System Hardening** - Automated STIG/CIS baseline application
- **Credential Protection** - LSA Protection, Credential Guard, WDigest disabled
- **Audit Logging** - Comprehensive PowerShell and command-line auditing
- **Network Isolation** - Firewall profiles and traffic monitoring
- **Anti-Forensics** - DoD 5220.22-M secure deletion, log sanitization

#### 🛠️ Tool Management
- **Intelligent Updates** - Signature verification and rollback support
- **Dependency Resolution** - Automated prerequisite installation
- **Version Control** - Track and manage tool versions
- **License Compliance** - Automated license tracking

#### 🌐 Network Automation
- **VPN/Tunnel Setup** - Automated OpenVPN, WireGuard configuration
- **Proxy Chains** - Dynamic proxy routing
- **C2 Infrastructure** - Command & Control setup automation
- **Traffic Anonymization** - TOR, I2P integration

---

## 💻 System Requirements

### Minimum Requirements
- **OS**: Windows 10 Pro/Enterprise (21H2+) or Windows 11 Pro/Enterprise
- **CPU**: Intel i5 / AMD Ryzen 5 (4 cores)
- **RAM**: 16 GB
- **Storage**: 256 GB SSD
- **Network**: 1 Gbps Ethernet
- **Graphics**: DirectX 12 compatible

### Recommended Requirements
- **OS**: Windows 11 Pro/Enterprise (Latest)
- **CPU**: Intel i7 / AMD Ryzen 7 (8+ cores)
- **RAM**: 32 GB or more
- **Storage**: 512 GB NVMe SSD
- **Network**: 10 Gbps Ethernet + WiFi 6
- **Graphics**: Dedicated GPU (for password cracking)
- **TPM**: 2.0 (for Credential Guard)

### Hardware Security (Optional)
- TPM 2.0 Module
- Hardware Security Key (YubiKey)
- Compatible WiFi adapter for wireless testing

---

## 📦 Installation

### Method 1: ISO Installation (Recommended)

1. **Download DARKWIN ISO**
   ```powershell
   # Download from official source
   Invoke-WebRequest -Uri "https://releases.darkwin.io/v3.0.0/darkwin-3.0.0.iso" -OutFile "darkwin.iso"
   ```

2. **Create Bootable Media**
   ```powershell
   # Using Rufus or Windows USB/DVD Download Tool
   # Or use DARKWIN USB creator
   .\scripts\build_automation\usb_creator.ps1 -IsoPath "darkwin.iso" -UsbDrive "E:"
   ```

3. **Install Windows**
   - Boot from USB/DVD
   - Follow installation wizard
   - Select "DARKWIN Professional" edition
   - Complete Windows setup

4. **Post-Installation**
   ```powershell
   # Automatic first-run script will execute
   # Or manually run:
   C:\DARKWIN\Scripts\DARKWIN_FirstRun.ps1
   ```

### Method 2: Existing Windows Installation

1. **Clone Repository**
   ```powershell
   git clone https://github.com/darkwin/darkwin-os.git C:\DARKWIN
   cd C:\DARKWIN
   ```

2. **Run Installation Script**
   ```powershell
   # Administrator PowerShell required
   .\scripts\installation\tool_orchestrator.ps1 -ToolSet Full
   ```

3. **Apply Security Hardening**
   ```powershell
   .\scripts\security\hardening_engine.ps1 -Profile Balanced -ComplianceFramework CIS
   ```

### Method 3: VM Deployment

```powershell
# Automated VM provisioning
.\scripts\build_automation\vm_provisioner_complete.ps1 `
    -Platform VMware `
    -VMName "DARKWIN-Lab" `
    -Memory 32GB `
    -CPU 8 `
    -Disk 500GB
```

---

## 🎮 Quick Start

### First Boot Configuration

1. **Initialize Credential Vault**
   ```powershell
   .\scripts\security\credential_vault.ps1 -Action Store -Category Network -Name "Lab_Router" -Username "admin"
   ```

2. **Check Tool Installation**
   ```powershell
   .\scripts\maintenance\update_manager_advanced.ps1 -Mode Check
   ```

3. **Run System Validation**
   ```powershell
   .\scripts\installation\system_validator.ps1
   ```

### Daily Operations

```powershell
# Start Metasploit
msfconsole

# Launch Burp Suite
& "C:\Program Files\BurpSuiteProfessional\BurpSuitePro.exe"

# Network Scan
nmap -sS -sV -O -p- 192.168.1.0/24 -oA scan_results

# Password Cracking
hashcat -m 1000 -a 0 hashes.txt rockyou.txt

# Web Fuzzing
ffuf -u https://target.com/FUZZ -w wordlist.txt
```

### Cleanup After Engagement

```powershell
# Anti-forensics cleanup
.\scripts\security\anti_forensics\anti_forensics_toolkit.ps1 -Mode CleanupAll -SecureErase
```

---

## 🗂️ Tool Categories

DARKWIN includes 800+ tools across multiple categories:

### 🔍 Reconnaissance (50+ tools)
- **OSINT**: Maltego, theHarvester, Recon-ng, SpiderFoot, Shodan CLI
- **Network Discovery**: Nmap, Masscan, RustScan, Angry IP Scanner
- **DNS Intelligence**: DNSRecon, Fierce, Amass, Subfinder
- **Social Engineering**: SET, Gophish, King Phisher

### 🌐 Web Application Security (100+ tools)
- **Proxies**: Burp Suite Professional, OWASP ZAP, Caido
- **Scanners**: Nikto, Nuclei, Wapiti, W3af, Acunetix
- **SQL Injection**: SQLMap, jSQL Injection, NoSQLMap
- **XSS Tools**: XSSer, XSStrike, Xenotix
- **Fuzzers**: Ffuf, Gobuster, Wfuzz, DirBuster

### 💥 Exploitation (75+ tools)
- **Frameworks**: Metasploit, Empire, Covenant, Cobalt Strike
- **Shells**: Weevely, PHP shells, ASP.NET shells
- **Exploit Development**: Immunity Debugger, x64dbg, OllyDbg
- **Privilege Escalation**: WinPEAS, PowerUp, Watson

### 🔐 Password Attacks (40+ tools)
- **Hash Cracking**: Hashcat, John the Ripper, PasswordPro
- **Network Auth**: Hydra, Medusa, Ncrack, Patator
- **Windows**: CrackMapExec, Responder, Impacket
- **Cloud**: Pacu (AWS), ROADtools (Azure), GCPBucketBrute

### 📡 Wireless Security (30+ tools)
- **WiFi**: Aircrack-ng suite, Wifite2, Kismet, WiFi Pineapple
- **Bluetooth**: BlueZ, Ubertooth, Btlejack
- **RFID/NFC**: Proxmark3, Chameleon Mini, libnfc

### 🔬 Digital Forensics (60+ tools)
- **Memory Analysis**: Volatility 3, Rekall, MemProcFS
- **Disk Forensics**: Autopsy, FTK Imager, X-Ways Forensics
- **Network Forensics**: Wireshark, NetworkMiner, Zeek
- **Mobile Forensics**: MobSF, APKTool, Jadx

### ☁️ Cloud Security (45+ tools)
- **AWS**: Pacu, Prowler, ScoutSuite, CloudMapper
- **Azure**: ROADtools, MicroBurst, Azure Hound
- **GCP**: GCP Scanner, gcp-audit, cloud-forensics
- **Kubernetes**: kube-hunter, kube-bench, kubeletctl

[See complete tool list in documentation](./documentation/tool_catalog.md)

---

## 🛡️ Security Framework

### Hardening Features

DARKWIN implements multiple security layers:

1. **OS-Level Hardening**
   - SMBv1 disabled, SMB encryption enabled
   - LLMNR/NetBIOS disabled
   - Windows Firewall (Block-by-default)
   - AutoRun/AutoPlay disabled
   - UAC properly configured

2. **Credential Protection**
   - Credential Guard (Enterprise)
   - LSA Protection (RunAsPPL)
   - WDigest disabled
   - Password policy (14 char minimum, 90-day expiry)
   - Account lockout (5 attempts, 30 min)

3. **Audit & Logging**
   - Advanced Audit Policy (all critical events)
   - PowerShell Enhanced Logging
   - Command-line process auditing
   - Centralized log collection

4. **Network Security**
   - Network Protection enabled
   - DNS-over-HTTPS
   - Firewall logging
   - Traffic monitoring

### Anti-Forensics

```powershell
# Selective cleanup
.\anti_forensics_toolkit.ps1 -Mode Selective -Targets @("EventLogs", "Prefetch", "PowerShellHistory")

# Complete cleanup with secure erasure
.\anti_forensics_toolkit.ps1 -Mode CleanupAll -SecureErase -EraseIterations 7

# Emergency mode
.\anti_forensics_toolkit.ps1 -Mode Emergency
```

### Credential Vault

```powershell
# Store credentials
.\credential_vault.ps1 -Action Store -Category SSH -Name "Production_Server" `
    -Username "root" -Password (ConvertTo-SecureString "P@ssw0rd" -AsPlainText -Force) `
    -Metadata @{IP="192.168.1.100"; Port=22}

# Retrieve credentials
.\credential_vault.ps1 -Action Retrieve -Category SSH -Name "Production_Server"

# List all credentials
.\credential_vault.ps1 -Action List
```

---

## 📚 Documentation

Complete documentation available in `/documentation`:

- **[User Guide](./documentation/user_guides/quick_start_guide.md)** - Getting started and basic operations
- **[Tool Usage Guides](./documentation/user_guides/tool_usage_guides/)** - Individual tool tutorials
- **[API Documentation](./documentation/technical_docs/api_documentation.md)** - Integration and automation
- **[Customization Guide](./documentation/technical_docs/customization_guide.md)** - Modify and extend DARKWIN
- **[Troubleshooting](./documentation/user_guides/troubleshooting.md)** - Common issues and solutions
- **[Compliance Guides](./documentation/compliance/)** - NIST, ISO27001, PCI-DSS

---

## ⚖️ Legal & Compliance

### ⚠️ LEGAL DISCLAIMER

**DARKWIN is intended for AUTHORIZED security testing ONLY.**

### Permitted Uses
✅ Authorized penetration testing with signed agreements  
✅ Red team exercises with corporate authorization  
✅ Security research in controlled environments  
✅ Educational purposes in isolated labs  
✅ Compliance testing (PCI-DSS, HIPAA, SOX)  
✅ Digital forensics with proper warrants

### Prohibited Uses
❌ Unauthorized access to systems or networks  
❌ Distribution of malware or exploits  
❌ Privacy law violations  
❌ Corporate espionage  
❌ Any illegal activities

### User Responsibility

By using DARKWIN, you agree to:
1. Obtain proper authorization before testing
2. Comply with all applicable laws and regulations
3. Use tools ethically and responsibly
4. Maintain proper documentation of engagements
5. Report vulnerabilities through responsible disclosure

**The developers of DARKWIN assume NO LIABILITY for misuse.**

### Compliance Frameworks

DARKWIN supports testing against:
- NIST Cybersecurity Framework
- ISO/IEC 27001
- PCI-DSS v4.0
- OWASP Top 10
- PTES (Penetration Testing Execution Standard)
- GDPR (privacy considerations)

---

## 🆘 Support

### Community Support
- **Discord**: https://discord.gg/darkwin
- **Forum**: https://forum.darkwin.io
- **GitHub Issues**: https://github.com/darkwin/darkwin-os/issues

### Enterprise Support
- **Email**: viphacker.100.org@gmail.com
- **Documentation**: https://docs.darkwin.io
- **Training**: https://training.darkwin.io

### Contributing

We welcome contributions! Please see [CONTRIBUTING.md](./CONTRIBUTING.md)

---

## 📄 License

DARKWIN is proprietary software. See [LICENSE](./LICENSE) for terms.

Individual tools maintain their respective licenses. See [LICENSES](./LICENSES/) directory.

---

## 🙏 Acknowledgments

DARKWIN integrates tools from the security community. We thank all tool developers and the open-source security community.

---

<p align="center">
  <strong>Made with ❤️ by the DARKWIN Team</strong><br>
  <em>Empowering Security Professionals Worldwide</em>
</p>

<p align="center">
  ⭐ Star us on GitHub | 🐛 Report Issues | 💬 Join Community
</p>
