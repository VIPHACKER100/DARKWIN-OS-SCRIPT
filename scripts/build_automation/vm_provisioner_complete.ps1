#Requires -RunAsAdministrator
<#
.SYNOPSIS
    DARKWIN VM Provisioner - Automated virtual machine deployment
.DESCRIPTION
    Creates and configures DARKWIN virtual machines across multiple platforms
    (VMware, VirtualBox, Hyper-V) with automated resource allocation and ISO mounting.
.PARAMETER Platform
    VM platform (VMware, VirtualBox, HyperV)
.PARAMETER VMName
    Name of the virtual machine
.PARAMETER CPUCores
    Number of CPU cores
.PARAMETER MemoryGB
    RAM in GB
.PARAMETER DiskSizeGB
    Disk size in GB
.PARAMETER ISOPath
    Path to DARKWIN ISO
.EXAMPLE
    .\vm_provisioner_complete.ps1 -Platform VMware -VMName "DARKWIN-Lab" -CPUCores 8 -MemoryGB 32 -DiskSizeGB 500
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("VMware", "VirtualBox", "HyperV")]
    [string]$Platform,
    
    [Parameter(Mandatory = $true)]
    [string]$VMName,
    
    [Parameter(Mandatory = $false)]
    [int]$CPUCores = 4,
    
    [Parameter(Mandatory = $false)]
    [int]$MemoryGB = 16,
    
    [Parameter(Mandatory = $false)]
    [int]$DiskSizeGB = 256,
    
    [Parameter(Mandatory = $false)]
    [string]$ISOPath = "",
    
    [Parameter(Mandatory = $false)]
    [ValidateSet("NAT", "Bridged", "HostOnly", "Internal")]
    [string]$NetworkMode = "NAT",
    
    [Parameter(Mandatory = $false)]
    [switch]$StartVM
)

$ErrorActionPreference = "Stop"

function Write-VMLog {
    param([string]$Message, [string]$Level = "INFO")
    
    $color = switch ($Level) {
        "INFO" { "Cyan" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        "ERROR" { "Red" }
    }
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $color
}

function New-VMwareVM {
    Write-VMLog "Creating VMware virtual machine..." -Level INFO
    
    $vmxPath = "C:\Virtual Machines\$VMName\$VMName.vmx"
    $vmDir = Split-Path $vmxPath -Parent
    
    if (-not (Test-Path $vmDir)) {
        New-Item -ItemType Directory -Path $vmDir -Force | Out-Null
    }
    
    # Create virtual disk
    $vmdkPath = Join-Path $vmDir "$VMName.vmdk"
    & "C:\Program Files (x86)\VMware\VMware Workstation\vmware-vdiskmanager.exe" -c -s "$($DiskSizeGB)GB" -a lsilogic -t 0 $vmdkPath
    
    # Generate VMX configuration
    $vmxContent = @"
.encoding = "windows-1252"
config.version = "8"
virtualHW.version = "19"
vmci0.present = "TRUE"
hpet0.present = "TRUE"
displayName = "$VMName"
guestOS = "windows9-64"
numvcpus = "$CPUCores"
cpuid.coresPerSocket = "$CPUCores"
memsize = "$($MemoryGB * 1024)"
scsi0.present = "TRUE"
scsi0.virtualDev = "lsilogic"
scsi0:0.present = "TRUE"
scsi0:0.fileName = "$VMName.vmdk"
ide1:0.present = "TRUE"
ide1:0.deviceType = "cdrom-image"
ide1:0.fileName = "$ISOPath"
ethernet0.present = "TRUE"
ethernet0.connectionType = "$(if ($NetworkMode -eq 'NAT') {'nat'} elseif ($NetworkMode -eq 'Bridged') {'bridged'} else {'hostonly'})"
ethernet0.virtualDev = "e1000"
usb.present = "TRUE"
ehci.present = "TRUE"
sound.present = "TRUE"
sound.fileName = "-1"
sound.autodetect = "TRUE"
"@
    
    Set-Content -Path $vmxPath -Value $vmxContent -Force
    Write-VMLog "VM created: $vmxPath" -Level SUCCESS
    
    if ($StartVM) {
        & "C:\Program Files (x86)\VMware\VMware Workstation\vmrun.exe" start $vmxPath
        Write-VMLog "VM started" -Level SUCCESS
    }
}

function New-VirtualBoxVM {
    Write-VMLog "Creating VirtualBox virtual machine..." -Level INFO
    
    # Create VM
    & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" createvm --name $VMName --ostype "Windows10_64" --register
    
    # Configure resources
    & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" modifyvm $VMName --memory $($MemoryGB * 1024) --cpus $CPUCores --vram 128
    
    # Create and attach disk
    $vdiPath = "C:\Users\$env:USERNAME\VirtualBox VMs\$VMName\$VMName.vdi"
    & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" createhd --filename $vdiPath --size $($DiskSizeGB * 1024)
    & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" storagectl $VMName --name "SATA Controller" --add sata --controller IntelAHCI
    & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" storageattach $VMName --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium $vdiPath
    
    # Attach ISO
    if ($ISOPath) {
        & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" storagectl $VMName --name "IDE Controller" --add ide
        & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" storageattach $VMName --storagectl "IDE Controller" --port 0 --device 0 --type dvddrive --medium $ISOPath
    }
    
    # Configure network
    $networkType = switch ($NetworkMode) {
        "NAT" { "nat" }
        "Bridged" { "bridged" }
        "HostOnly" { "hostonly" }
        default { "nat" }
    }
    & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" modifyvm $VMName --nic1 $networkType
    
    Write-VMLog "VM created successfully" -Level SUCCESS
    
    if ($StartVM) {
        & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" startvm $VMName
        Write-VMLog "VM started" -Level SUCCESS
    }
}

function New-HyperVVM {
    Write-VMLog "Creating Hyper-V virtual machine..." -Level INFO
    
    # Create VM
    $vm = New-VM -Name $VMName -MemoryStartupBytes ($MemoryGB * 1GB) -Generation 2 -NewVHDPath "C:\Hyper-V\$VMName\$VMName.vhdx" -NewVHDSizeBytes ($DiskSizeGB * 1GB)
    
    # Configure processors
    Set-VMProcessor -VMName $VMName -Count $CPUCores
    
    # Add DVD drive and mount ISO
    if ($ISOPath) {
        Add-VMScsiController -VMName $VMName
        Add-VMDvdDrive -VMName $VMName -Path $ISOPath
    }
    
    # Configure network
    $switchName = switch ($NetworkMode) {
        "NAT" { "Default Switch" }
        "Bridged" { "External Switch" }
        "Internal" { "Internal Switch" }
        default { "Default Switch" }
    }
    
    Add-VMNetworkAdapter -VMName $VMName -SwitchName $switchName
    
    # Configure boot order
    $dvd = Get-VMDvdDrive -VMName $VMName
    $disk = Get-VMHardDiskDrive -VMName $VMName
    Set-VMFirmware -VMName $VMName -BootOrder $dvd, $disk
    
    Write-VMLog "VM created successfully" -Level SUCCESS
    
    if ($StartVM) {
        Start-VM -Name $VMName
        Write-VMLog "VM started" -Level SUCCESS
    }
}

# Main execution
Write-VMLog "========================================" -Level INFO
Write-VMLog "DARKWIN VM Provisioner v3.0" -Level INFO
Write-VMLog "Platform: $Platform" -Level INFO
Write-VMLog "VM Name: $VMName" -Level INFO
Write-VMLog "Resources: $CPUCores cores, $MemoryGB GB RAM, $DiskSizeGB GB disk" -Level INFO
Write-VMLog "========================================" -Level INFO

switch ($Platform) {
    "VMware" { New-VMwareVM }
    "VirtualBox" { New-VirtualBoxVM }
    "HyperV" { New-HyperVVM }
}

Write-VMLog "========================================" -Level SUCCESS
Write-VMLog "VM Provisioning Complete!" -Level SUCCESS
Write-VMLog "VM Name: $VMName" -Level INFO
Write-VMLog "========================================" -Level SUCCESS
