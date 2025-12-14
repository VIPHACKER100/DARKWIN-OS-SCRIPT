# DARKWIN v3.0 - Master Index

**Welcome to DARKWIN - Professional Penetration Testing Platform**

This index provides quick navigation to all platform components and documentation.

---

## 📚 Documentation Index

### Getting Started (Start Here!)
1. **[README.md](README.md)** - Platform overview, features, and introduction
2. **[SETUP.md](SETUP.md)** - Complete installation guide (3 methods)
3. **[QUICK_REFERENCE.md](QUICK_REFERENCE.md)** - Essential commands cheat sheet
4. **[DARKWIN_FirstRun.ps1](DARKWIN_FirstRun.ps1)** - Interactive setup wizard (RUN THIS FIRST!)

### Architecture & Design
5. **[ARCHITECTURE.md](ARCHITECTURE.md)** - Visual diagrams and system architecture
6. **[PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md)** - Complete file structure
7. **[SUMMARY.md](SUMMARY.md)** - Comprehensive project summary

### User Guides
8. **[quick_start_guide.md](documentation/user_guides/quick_start_guide.md)** - Daily workflows and essential commands
9. **[troubleshooting.md](documentation/user_guides/troubleshooting.md)** - Common issues and solutions

### Compliance & Legal
10. **[nist_mapping.md](documentation/compliance/nist_mapping.md)** - NIST Cybersecurity Framework alignment
11. **[ethical_guidelines.md](documentation/legal/ethical_guidelines.md)** - Usage ethics and legal requirements

### Project Management
12. **[CHANGELOG.md](CHANGELOG.md)** - Version history and release notes
13. **[CONTRIBUTING.md](CONTRIBUTING.md)** - How to contribute to the project
14. **[LICENSE](LICENSE)** - MIT License and third-party notices
15. **[VERSION](VERSION)** - Current version information

---

## 🛠️ Scripts Index

### Setup & Initialization
- **[DARKWIN_FirstRun.ps1](DARKWIN_FirstRun.ps1)** - Interactive first-run setup wizard
- **[DarkwinHelpers.psm1](scripts/DarkwinHelpers.psm1)** - PowerShell helper function module

### Build Automation (2 scripts)
- **[iso_builder_main.ps1](scripts/build_automation/iso_builder_main.ps1)** - Master ISO builder with NTLite
- **[vm_provisioner_complete.ps1](scripts/build_automation/vm_provisioner_complete.ps1)** - Multi-platform VM deployment

### Installation & Validation (2 scripts)
- **[tool_orchestrator.ps1](scripts/installation/tool_orchestrator.ps1)** - Automated tool installation (800+ tools)
- **[system_validator.ps1](scripts/installation/system_validator.ps1)** - Comprehensive installation verification

### Security Framework (3 scripts)
- **[hardening_engine.ps1](scripts/security/hardening_engine.ps1)** - STIG/CIS/NIST compliance automation
- **[credential_vault.ps1](scripts/security/credential_vault.ps1)** - AES-256+TPM encrypted credential storage
- **[anti_forensics_toolkit.ps1](scripts/security/anti_forensics/anti_forensics_toolkit.ps1)** - DoD 5220.22-M secure deletion

### Management Systems (2 scripts)
- **[update_manager_advanced.ps1](scripts/maintenance/update_manager_advanced.ps1)** - Version control and rollback
- **[license_manager.ps1](scripts/maintenance/license_manager.ps1)** - License compliance tracking

### Network Automation (1 script)
- **[network_orchestrator.ps1](scripts/networking/network_orchestrator.ps1)** - VPN/TOR/Proxy automation

---

## 📦 Configuration Files

- **[tools_manifest.json](config/tool_management/tools_manifest.json)** - 800+ security tools catalog

---

## 🚀 Quick Start Paths

### Path 1: Complete Beginner
```
1. Read README.md
2. Run DARKWIN_FirstRun.ps1
3. Follow the wizard prompts
4. Read quick_start_guide.md
5. Start testing!
```

### Path 2: Experienced User
```
1. Review ARCHITECTURE.md
2. Run system_validator.ps1
3. Install tools: tool_orchestrator.ps1 -ToolSet Full
4. Apply hardening: hardening_engine.ps1 -Profile Balanced
5. Check QUICK_REFERENCE.md for commands
```

### Path 3: Developer/Contributor
```
1. Read CONTRIBUTING.md
2. Review PROJECT_STRUCTURE.md
3. Check existing scripts in scripts/
4. Review tools_manifest.json
5. Submit pull requests
```

---

## 📊 File Statistics

| Category | Count | Lines |
|----------|-------|-------|
| PowerShell Scripts | 12 | 7,200+ |
| Documentation Files | 12 | 3,000+ |
| Configuration Files | 1 | 500+ |
| Metadata Files | 2 | - |
| **TOTAL** | **27** | **10,700+** |

---

## 🎯 Common Tasks Quick Links

### Installation
- [First-time setup](DARKWIN_FirstRun.ps1)
- [Manual installation](SETUP.md#method-2-existing-windows-overlay)
- [VM deployment](SETUP.md#method-3-virtual-machine)

### Security
- [Apply hardening](QUICK_REFERENCE.md#security-operations)
- [Manage credentials](QUICK_REFERENCE.md#security-operations)
- [Clean evidence](QUICK_REFERENCE.md#security-operations)

### Tools
- [Install tools](QUICK_REFERENCE.md#tool-management)
- [Update tools](QUICK_REFERENCE.md#tool-management)
- [Tool catalog](config/tool_management/tools_manifest.json)

### Network
- [VPN setup](QUICK_REFERENCE.md#network-configuration)
- [TOR configuration](QUICK_REFERENCE.md#network-configuration)
- [Proxy chains](QUICK_REFERENCE.md#network-configuration)

### Troubleshooting
- [Common issues](documentation/user_guides/troubleshooting.md)
- [Validation](QUICK_REFERENCE.md#validation--reports)
- [Logs location](QUICK_REFERENCE.md#important-directories)

---

## 🔗 External Resources

### Official Links
- **Website**: https://darkwin.free.nf
- **Documentation**: https://darkwin-os.vercel.app
- **GitHub Repository**: https://github.com/darkwin/darkwin-os

### Support
- **Email**: viphacker.100.org@gmail.com
- **Website**: https://darkwin.free.nf

---

## ⚠️ Important Reminders

### Legal & Ethical
- ✅ Always obtain written authorization before testing
- ✅ Follow ethical guidelines in [ethical_guidelines.md](documentation/legal/ethical_guidelines.md)
- ✅ Comply with all applicable laws and regulations
- ✅ Use for authorized security testing only

### Security
- ✅ Keep tools updated regularly
- ✅ Use strong passwords in credential vault
- ✅ Enable TPM if available
- ✅ Review security hardening settings
- ✅ Clean evidence after engagements

### Best Practices
- ✅ Document all testing activities
- ✅ Maintain engagement scope
- ✅ Follow responsible disclosure
- ✅ Keep backups of important data
- ✅ Regular compliance audits

---

## 📞 Need Help?

1. **Check Documentation**: Start with README.md and SETUP.md
2. **Search Issues**: Check GitHub issues for similar problems
3. **Read Troubleshooting**: See troubleshooting.md for common fixes
4. **Ask Community**: Join Discord for real-time help
5. **Contact Support**: Email viphacker.100.org@gmail.com for assistance

---

## 🎓 Learning Path

### Week 1: Setup & Basics
- Day 1-2: Installation and setup
- Day 3-4: Tool familiarization
- Day 5-7: Basic reconnaissance and scanning

### Week 2: Web Application Testing
- Day 1-3: Burp Suite and OWASP ZAP
- Day 4-5: SQL injection and XSS
- Day 6-7: Web fuzzing and enumeration

### Week 3: Network & Exploitation
- Day 1-3: Network scanning and enumeration
- Day 4-5: Metasploit framework
- Day 6-7: Password attacks

### Week 4: Advanced Topics
- Day 1-2: Wireless security
- Day 3-4: Digital forensics
- Day 5-6: Cloud security testing
- Day 7: Review and practice

---

## 🏆 Certification Preparation

DARKWIN supports preparation for:
- **OSCP** (Offensive Security Certified Professional)
- **CEH** (Certified Ethical Hacker)
- **PNPT** (Practical Network Penetration Tester)
- **GPEN** (GIAC Penetration Tester)
- **eWPT** (eLearnSecurity Web Penetration Tester)

---

## 📅 Maintenance Schedule

### Daily
- Check for critical updates
- Review audit logs
- Backup important data

### Weekly
- Update tools: `update_manager_advanced.ps1 -Mode Update`
- Validate installation: `system_validator.ps1`
- Review license compliance

### Monthly
- Full system validation
- Security hardening audit
- Compliance reporting
- Backup rotation

### Quarterly
- Major version updates
- Security framework review
- Tool catalog cleanup
- Documentation updates

---

## 🎉 You're Ready!

The DARKWIN platform is fully configured and ready for professional penetration testing operations.

**Start with:** `.\DARKWIN_FirstRun.ps1`

**Happy Hacking! 🛡️**

---

*DARKWIN v3.0 - Empowering Security Professionals Worldwide*

*Last Updated: December 15, 2024*
