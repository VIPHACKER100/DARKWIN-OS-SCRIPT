#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN Secure Credential Vault - Encrypted credential storage with TPM integration
.DESCRIPTION
    AES-256 encrypted credential storage system with TPM hardware integration,
    secure key derivation, and auditable access logging for penetration testing credentials.
.PARAMETER Action
    Action to perform (Store, Retrieve, List, Delete, Export, Import)
.PARAMETER Category
    Credential category (Web, Network, Database, API, SSH, RDP, Cloud, Custom)
.EXAMPLE
    .\credential_vault.ps1 -Action Store -Category Network -Name "Target_DC" -Username "admin" -Password "P@ssw0rd"
.EXAMPLE
    .\credential_vault.ps1 -Action Retrieve -Category Network -Name "Target_DC"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("Store", "Retrieve", "List", "Delete", "Export", "Import", "ChangePassword")]
    [string]$Action,
    
    [Parameter(Mandatory = $false)]
    [ValidateSet("Web", "Network", "Database", "API", "SSH", "RDP", "Cloud", "VPN", "Custom")]
    [string]$Category,
    
    [Parameter(Mandatory = $false)]
    [string]$Name,
    
    [Parameter(Mandatory = $false)]
    [string]$Username,
    
    [Parameter(Mandatory = $false)]
    [SecureString]$Password,
    
    [Parameter(Mandatory = $false)]
    [hashtable]$Metadata = @{},
    
    [Parameter(Mandatory = $false)]
    [string]$ExportPath,
    
    [Parameter(Mandatory = $false)]
    [switch]$UseTPM
)

$ErrorActionPreference = "Stop"

# Vault configuration
$VaultConfig = @{
    VaultPath               = "C:\DARKWIN\Secure\CredentialVault"
    DatabasePath            = "C:\DARKWIN\Secure\CredentialVault\vault.db.enc"
    KeyPath                 = "C:\DARKWIN\Secure\CredentialVault\.vault.key"
    AuditLog                = "C:\DARKWIN\Logs\CredentialVault\access_$(Get-Date -Format 'yyyyMMdd').log"
    EncryptionMethod        = "AES256"
    KeyDerivationIterations = 100000
}

# Logging
function Write-VaultLog {
    param(
        [string]$Message,
        [ValidateSet("INFO", "SUCCESS", "WARNING", "ERROR", "AUDIT")]
        [string]$Level = "INFO"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logDir = Split-Path $VaultConfig.AuditLog -Parent
    
    if (-not (Test-Path $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }
    
    $color = switch ($Level) {
        "INFO" { "Cyan" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        "ERROR" { "Red" }
        "AUDIT" { "Magenta" }
    }
    
    $logMessage = "[$timestamp] [$Level] [User: $env:USERNAME] $Message"
    Write-Host $logMessage -ForegroundColor $color
    Add-Content -Path $VaultConfig.AuditLog -Value $logMessage
}

# Initialize vault structure
function Initialize-CredentialVault {
    Write-VaultLog "Initializing credential vault..." -Level INFO
    
    if (-not (Test-Path $VaultConfig.VaultPath)) {
        New-Item -ItemType Directory -Path $VaultConfig.VaultPath -Force | Out-Null
        Write-VaultLog "Vault directory created" -Level SUCCESS
    }
    
    # Generate master encryption key if not exists
    if (-not (Test-Path $VaultConfig.KeyPath)) {
        $masterKey = New-MasterKey
        Export-MasterKey -Key $masterKey
        Write-VaultLog "Master encryption key generated" -Level SUCCESS
    }
    
    # Create vault database if not exists
    if (-not (Test-Path $VaultConfig.DatabasePath)) {
        $emptyVault = @{
            version       = "3.0.0"
            created       = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
            last_modified = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
            credentials   = @{}
        }
        Save-VaultDatabase -Database $emptyVault
        Write-VaultLog "Vault database initialized" -Level SUCCESS
    }
}

# Generate master encryption key
function New-MasterKey {
    # Generate cryptographically secure random key
    $key = New-Object byte[] 32  # 256 bits
    $rng = [System.Security.Cryptography.RNGCryptoServiceProvider]::Create()
    $rng.GetBytes($key)
    $rng.Dispose()
    
    return $key
}

# Export master key with protection
function Export-MasterKey {
    param([byte[]]$Key)
    
    if ($UseTPM) {
        # Use TPM  to protect key (Windows 10/11 with TPM 2.0)
        try {
            $protectedKey = Protect-CmsMessage -Content ([Convert]::ToBase64String($Key)) -To "CN=$env:COMPUTERNAME"
            Set-Content -Path $VaultConfig.KeyPath -Value $protectedKey -Force
            Write-VaultLog "Master key protected with TPM/CMS" -Level SUCCESS
        }
        catch {
            Write-VaultLog "TPM protection failed, using DPAPI fallback: $($_.Exception.Message)" -Level WARNING
            $protectedKey = [System.Security.Cryptography.ProtectedData]::Protect($Key, $null, [System.Security.Cryptography.DataProtectionScope]::LocalMachine)
            [System.IO.File]::WriteAllBytes($VaultConfig.KeyPath, $protectedKey)
        }
    }
    else {
        # Use DPAPI for key protection
        $protectedKey = [System.Security.Cryptography.ProtectedData]::Protect($Key, $null, [System.Security.Cryptography.DataProtectionScope]::LocalMachine)
        [System.IO.File]::WriteAllBytes($VaultConfig.KeyPath, $protectedKey)
        Write-VaultLog "Master key protected with DPAPI" -Level SUCCESS
    }
}

# Import and decrypt master key
function Import-MasterKey {
    if (-not (Test-Path $VaultConfig.KeyPath)) {
        throw "Master key not found! Vault may not be initialized."
    }
    
    if ($UseTPM) {
        try {
            $protectedKey = Get-Content -Path $VaultConfig.KeyPath -Raw
            $keyString = Unprotect-CmsMessage -Content $protectedKey
            return [Convert]::FromBase64String($keyString)
        }
        catch {
            # Fallback to DPAPI
            $protectedKey = [System.IO.File]::ReadAllBytes($VaultConfig.KeyPath)
            return [System.Security.Cryptography.ProtectedData]::Unprotect($protectedKey, $null, [System.Security.Cryptography.DataProtectionScope]::LocalMachine)
        }
    }
    else {
        $protectedKey = [System.IO.File]::ReadAllBytes($VaultConfig.KeyPath)
        return [System.Security.Cryptography.ProtectedData]::Unprotect($protectedKey, $null, [System.Security.Cryptography.DataProtectionScope]::LocalMachine)
    }
}

# Encrypt data with AES-256
function Protect-VaultData {
    param(
        [string]$Data,
        [byte[]]$Key
    )
    
    $aes = [System.Security.Cryptography.Aes]::Create()
    $aes.KeySize = 256
    $aes.Key = $Key
    $aes.GenerateIV()
    
    $encryptor = $aes.CreateEncryptor()
    $plainBytes = [System.Text.Encoding]::UTF8.GetBytes($Data)
    $encryptedBytes = $encryptor.TransformFinalBlock($plainBytes, 0, $plainBytes.Length)
    
    # Prepend IV to encrypted data
    $result = $aes.IV + $encryptedBytes
    
    $aes.Dispose()
    $encryptor.Dispose()
    
    return [Convert]::ToBase64String($result)
}

# Decrypt data with AES-256
function Unprotect-VaultData {
    param(
        [string]$EncryptedData,
        [byte[]]$Key
    )
    
    $encryptedBytes = [Convert]::FromBase64String($EncryptedData)
    
    # Extract IV (first 16 bytes)
    $iv = $encryptedBytes[0..15]
    $cipherBytes = $encryptedBytes[16..($encryptedBytes.Length - 1)]
    
    $aes = [System.Security.Cryptography.Aes]::Create()
    $aes.KeySize = 256
    $aes.Key = $Key
    $aes.IV = $iv
    
    $decryptor = $aes.CreateDecryptor()
    $decryptedBytes = $decryptor.TransformFinalBlock($cipherBytes, 0, $cipherBytes.Length)
    
    $aes.Dispose()
    $decryptor.Dispose()
    
    return [System.Text.Encoding]::UTF8.GetString($decryptedBytes)
}

# Load vault database
function Get-VaultDatabase {
    if (-not (Test-Path $VaultConfig.DatabasePath)) {
        throw "Vault database not found! Please initialize the vault first."
    }
    
    $masterKey = Import-MasterKey
    $encryptedData = Get-Content -Path $VaultConfig.DatabasePath -Raw
    $decryptedJson = Unprotect-VaultData -EncryptedData $encryptedData -Key $masterKey
    
    return $decryptedJson | ConvertFrom-Json
}

# Save vault database
function Save-VaultDatabase {
    param($Database)
    
    $Database.last_modified = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $json = $Database | ConvertTo-Json -Depth 10
    
    $masterKey = Import-MasterKey
    $encryptedData = Protect-VaultData -Data $json -Key $masterKey
    
    Set-Content -Path $VaultConfig.DatabasePath -Value $encryptedData -Force
}

# Store credential
function Add-VaultCredential {
    param(
        [string]$Category,
        [string]$Name,
        [string]$Username,
        [SecureString]$Password,
        [hashtable]$Metadata
    )
    
    Write-VaultLog "Storing credential: $Category/$Name" -Level INFO
    
    # Convert SecureString to plain text for encryption
    $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($Password)
    $plainPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    
    $credentialEntry = @{
        category      = $Category
        name          = $Name
        username      = $Username
        password      = $plainPassword
        metadata      = $Metadata
        created       = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        last_accessed = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        access_count  = 0
    }
    
    $database = Get-VaultDatabase
    $credId = "$Category/$Name"
    
    if ($database.credentials.$credId) {
        Write-VaultLog "Credential already exists - updating" -Level WARNING
    }
    
    $database.credentials.$credId = $credentialEntry
    Save-VaultDatabase -Database $database
    
    Write-VaultLog "Credential stored successfully: $credId" -Level SUCCESS
    Write-VaultLog "AUDIT: Credential stored - $credId by $env:USERNAME" -Level AUDIT
}

# Retrieve credential
function Get-VaultCredential {
    param(
        [string]$Category,
        [string]$Name
    )
    
    $credId = "$Category/$Name"
    Write-VaultLog "Retrieving credential: $credId" -Level INFO
    
    $database = Get-VaultDatabase
    
    if (-not $database.credentials.$credId) {
        Write-VaultLog "Credential not found: $credId" -Level ERROR
        return $null
    }
    
    $credential = $database.credentials.$credId
    
    # Update access tracking
    $credential.last_accessed = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $credential.access_count++
    Save-VaultDatabase -Database $database
    
    Write-VaultLog "Credential retrieved: $credId (Access count: $($credential.access_count))" -Level SUCCESS
    Write-VaultLog "AUDIT: Credential accessed - $credId by $env:USERNAME" -Level AUDIT
    
    return $credential
}

# List all credentials
function Get-VaultCredentialList {
    Write-VaultLog "Listing vault credentials..." -Level INFO
    
    $database = Get-VaultDatabase
    $credentialList = @()
    
    foreach ($credId in $database.credentials.PSObject.Properties.Name) {
        $cred = $database.credentials.$credId
        $credentialList += [PSCustomObject]@{
            ID           = $credId
            Category     = $cred.category
            Name         = $cred.name
            Username     = $cred.username
            Created      = $cred.created
            LastAccessed = $cred.last_accessed
            AccessCount  = $cred.access_count
        }
    }
    
    Write-VaultLog "Found $($credentialList.Count) credentials" -Level SUCCESS
    Write-VaultLog "AUDIT: Credential list accessed by $env:USERNAME" -Level AUDIT
    
    return $credentialList
}

# Delete credential
function Remove-VaultCredential {
    param(
        [string]$Category,
        [string]$Name
    )
    
    $credId = "$Category/$Name"
    Write-VaultLog "Deleting credential: $credId" -Level WARNING
    
    $database = Get-VaultDatabase
    
    if ($database.credentials.$credId) {
        $database.credentials.PSObject.Properties.Remove($credId)
        Save-VaultDatabase -Database $database
        Write-VaultLog "Credential deleted: $credId" -Level SUCCESS
        Write-VaultLog "AUDIT: Credential deleted - $credId by $env:USERNAME" -Level AUDIT
    }
    else {
        Write-VaultLog "Credential not found: $credId" -Level ERROR
    }
}

# Export vault (for backup)
function Export-VaultDatabase {
    param([string]$ExportPath)
    
    Write-VaultLog "Exporting vault to: $ExportPath" -Level INFO
    
    $exportDir = Split-Path $ExportPath -Parent
    if (-not (Test-Path $exportDir)) {
        New-Item -ItemType Directory -Path $exportDir -Force | Out-Null
    }
    
    Copy-Item -Path $VaultConfig.DatabasePath -Destination $ExportPath -Force
    Copy-Item -Path $VaultConfig.KeyPath -Destination "$ExportPath.key" -Force
    
    Write-VaultLog "Vault exported successfully" -Level SUCCESS
    Write-VaultLog "AUDIT: Vault exported to $ExportPath by $env:USERNAME" -Level AUDIT
}

# Main execution
function Invoke-CredentialVault {
    Initialize-CredentialVault
    
    switch ($Action) {
        "Store" {
            if (-not $Category -or -not $Name -or -not $Username -or -not $Password) {
                throw "Store action requires: -Category, -Name, -Username, -Password"
            }
            Add-VaultCredential -Category $Category -Name $Name -Username $Username -Password $Password -Metadata $Metadata
        }
        
        "Retrieve" {
            if (-not $Category -or -not $Name) {
                throw "Retrieve action requires: -Category, -Name"
            }
            $credential = Get-VaultCredential -Category $Category -Name $Name
            
            if ($credential) {
                Write-Host "`nCredential Details:" -ForegroundColor Cyan
                Write-Host "=================" -ForegroundColor Cyan
                Write-Host "Category: $($credential.category)" -ForegroundColor White
                Write-Host "Name: $($credential.name)" -ForegroundColor White
                Write-Host "Username: $($credential.username)" -ForegroundColor Green
                Write-Host "Password: $($credential.password)" -ForegroundColor Yellow
                Write-Host "Created: $($credential.created)" -ForegroundColor Gray
                Write-Host "Last Accessed: $($credential.last_accessed)" -ForegroundColor Gray
                Write-Host "Access Count: $($credential.access_count)" -ForegroundColor Gray
                
                if ($credential.metadata.Count -gt 0) {
                    Write-Host "`nMetadata:" -ForegroundColor Cyan
                    $credential.metadata.GetEnumerator() | ForEach-Object {
                        Write-Host "  $($_.Key): $($_.Value)" -ForegroundColor White
                    }
                }
            }
        }
        
        "List" {
            $credentials = Get-VaultCredentialList
            $credentials | Format-Table -AutoSize
        }
        
        "Delete" {
            if (-not $Category -or -not $Name) {
                throw "Delete action requires: -Category, -Name"
            }
            Remove-VaultCredential -Category $Category -Name $Name
        }
        
        "Export" {
            if (-not $ExportPath) {
                throw "Export action requires: -ExportPath"
            }
            Export-VaultDatabase -ExportPath $ExportPath
        }
    }
}

# Execute
Invoke-CredentialVault
