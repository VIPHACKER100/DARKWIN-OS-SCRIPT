# Contributing to DARKWIN

Thank you for your interest in contributing to DARKWIN! This document provides guidelines for contributing to the project.

---

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [How to Contribute](#how-to-contribute)
- [Development Setup](#development-setup)
- [Coding Standards](#coding-standards)
- [Testing Guidelines](#testing-guidelines)
- [Submitting Changes](#submitting-changes)

---

## Code of Conduct

### Our Pledge

We pledge to make participation in DARKWIN a harassment-free experience for everyone, regardless of:
- Age, body size, disability
- Ethnicity, gender identity
- Experience level
- Nationality, personal appearance
- Race, religion
- Sexual identity and orientation

### Our Standards

**Positive Behavior:**
- Using welcoming and inclusive language
- Being respectful of differing viewpoints
- Gracefully accepting constructive criticism
- Focusing on what is best for the community
- Showing empathy towards others

**Unacceptable Behavior:**
- Harassment, trolling, or insulting comments
- Publishing others' private information
- Inappropriate use of security tools
- Any conduct unethical or unprofessional

---

## How to Contribute

### Reporting Bugs

**Before submitting:**
1. Check existing GitHub issues
2. Verify it's reproducible
3. Collect system information

**Bug Report Template:**
```markdown
**Description:**
Brief description of the bug

**Steps to Reproduce:**
1. Step one
2. Step two
3. ...

**Expected Behavior:**
What should happen

**Actual Behavior:**
What actually happens

**Environment:**
- DARKWIN Version:
- Windows Version:
- PowerShell Version:

**Logs:**
Attach relevant log files
```

### Suggesting Features

**Feature Request Template:**
```markdown
**Feature Description:**
What feature do you want?

**Use Case:**
Why is this needed?

**Proposed Implementation:**
How should it work?

**Alternatives Considered:**
What other solutions did you consider?
```

### Adding Tools

To add a new security tool to the manifest:

1. **Tool Information Required:**
   - Name and version
   - Download URL
   - Installation type (exe, msi, portable, python, git)
   - Silent installation arguments
   - Dependencies
   - Verification command
   - License information

2. **Update `tools_manifest.json`:**
```json
{
  "name": "ToolName",
  "version": "1.0.0",
  "installer_url": "https://example.com/tool.exe",
  "installer_type": "exe",
  "silent_args": "/S",
  "verify_command": "toolname --version",
  "install_path": "C:\\DARKWIN\\Tools\\Category\\ToolName",
  "dependencies": [],
  "license": "MIT",
  "category_tags": ["category"],
  "priority": 2
}
```

3. **Test Installation:**
```powershell
.\scripts\installation\tool_orchestrator.ps1 -ToolName "ToolName"
```

---

## Development Setup

### Prerequisites

```powershell
# Install Git
winget install Git.Git

# Install Visual Studio Code
winget install Microsoft.VisualStudioCode

# Install PowerShell 7+
winget install Microsoft.PowerShell
```

### Clone Repository

```powershell
git clone https://github.com/darkwin/darkwin-os.git
cd darkwin-os
```

### Create Branch

```powershell
git checkout -b feature/your-feature-name
```

---

## Coding Standards

### PowerShell Style Guide

**1. Naming Conventions:**
```powershell
# Functions: Verb-Noun (PascalCase)
function Get-DarkwinVersion { }

# Variables: PascalCase
$ToolName = "Nmap"

# Constants: ALL_CAPS
$DARKWIN_VERSION = "3.0.0"
```

**2. Comment-Based Help:**
```powershell
<#
.SYNOPSIS
    Brief description
.DESCRIPTION
    Detailed description
.PARAMETER ParameterName
    Parameter description
.EXAMPLE
    Example usage
#>
```

**3. Error Handling:**
```powershell
try {
    # Code that might fail
}
catch {
    Write-Log "Error: $($_.Exception.Message)" -Level ERROR
    throw
}
```

**4. Logging:**
```powershell
function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [$Level] $Message"
    
    Write-Host $logMessage -ForegroundColor $color
    Add-Content -Path $LogPath -Value $logMessage
}
```

**5. Code Formatting:**
- 4 spaces for indentation (no tabs)
- Maximum line length: 120 characters
- Opening braces on same line
- Use explicit cmdlet names (not aliases)

### Documentation Standards

**Markdown Files:**
- Use clear, concise headings
- Include table of contents for long documents
- Use code blocks with language specification
- Add examples for all procedures
- Keep lines under 100 characters when possible

**README Files:**
- Overview at the top
- Installation instructions
- Usage examples
- Troubleshooting section
- Links to detailed documentation

---

## Testing Guidelines

### Before Submitting

1. **Test in Clean Environment:**
```powershell
# Run validation
.\scripts\installation\system_validator.ps1 -ValidationLevel Comprehensive

# Check for errors
Get-Content "C:\DARKWIN\Logs\*.log" | Select-String -Pattern "ERROR"
```

2. **Test Tool Installation:**
```powershell
# Test specific tool
.\scripts\installation\tool_orchestrator.ps1 -ToolName "YourTool" -Verbose

# Verify installation
Get-Command yourtool -ErrorAction SilentlyContinue
```

3. **Test Security Scripts:**
```powershell
# Run in audit mode first
.\scripts\security\hardening_engine.ps1 -AuditOnly -GenerateReport

# Review report before applying
Start-Process "C:\DARKWIN\Reports\Hardening_Report_*.html"
```

4. **Check Documentation:**
- Spell check all markdown files
- Verify all links work
- Test all code examples
- Ensure screenshots are current

---

## Submitting Changes

### Pull Request Process

1. **Ensure Quality:**
   - Code follows style guidelines
   - All tests pass
   - Documentation is updated
   - Changelog is updated

2. **Commit Messages:**
```
feat: Add Cobalt Strike integration to tools manifest

- Added Cobalt Strike to exploitation category
- Configured silent installation parameters
- Added license compliance notes
- Updated documentation

Fixes #123
```

**Commit Types:**
- `feat:` New feature
- `fix:` Bug fix
- `docs:` Documentation only
- `refactor:` Code refactoring
- `test:` Adding tests
- `chore:` Maintenance

3. **Create Pull Request:**
```markdown
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation update

## Testing
Describe testing performed

## Checklist
- [ ] Code follows style guidelines
- [ ] Documentation updated
- [ ] Changelog updated
- [ ] Tests added/updated
- [ ] No new warnings
```

4. **Review Process:**
   - Maintainer reviews code
   - Address feedback
   - Get approval
   - Merge to main

---

## Development Workflow

### Typical Contribution Flow

```powershell
# 1. Update your fork
git fetch upstream
git checkout main
git merge upstream/main

# 2. Create feature branch
git checkout -b feature/my-new-feature

# 3. Make changes
# Edit files...

# 4. Test changes
.\scripts\installation\system_validator.ps1

# 5. Commit changes
git add .
git commit -m "feat: Add my new feature"

# 6. Push to fork
git push origin feature/my-new-feature

# 7. Create pull request on GitHub
```

---

## Areas Needing Contributions

### High Priority

- [ ] Additional tool integrations
- [ ] Cloud platform support (AWS, Azure, GCP)
- [ ] Automated reporting templates
- [ ] CI/CD pipeline integration
- [ ] Docker container support

### Medium Priority

- [ ] Web-based management dashboard
- [ ] Mobile app for remote management
- [ ] Team collaboration features
- [ ] Advanced SIEM connectors
- [ ] Kubernetes deployment support

### Documentation

- [ ] Video tutorials
- [ ] Use case walkthroughs
- [ ] Tool-specific guides
- [ ] Translation to other languages
- [ ] FAQ expansion

---

## Community

### Communication Channels

- **GitHub Issues**: Bug reports and feature requests
- **GitHub Discussions**: General questions and discussions
- **Discord**: Real-time chat and support
- **Email**: viphacker.100.org@gmail.com

### Getting Help

If you need help contributing:
1. Check existing documentation
2. Search GitHub issues
3. Ask in Discord #contributors channel
4. Email the development team

---

## Recognition

Contributors will be:
- Listed in CONTRIBUTORS.md
- Mentioned in release notes
- Given contributor badge (for significant contributions)
- Invited to contributor calls (quarterly)

---

## License

By contributing, you agree that your contributions will be licensed under the same license as DARKWIN (Proprietary). You confirm that:
- You have the right to submit the contribution
- You grant DARKWIN rights to use your contribution
- Your contribution is your original work

---

## Questions?

Contact us at:
- **Email**: viphacker.100.org@gmail.com
- **Discord**: https://discord.gg/darkwin
- **GitHub**: https://github.com/darkwin/darkwin-os

---

**Thank you for contributing to DARKWIN! Together we make cybersecurity better. 🛡️**
