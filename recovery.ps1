# Windows Development Environment - Error Recovery & Diagnostics
# This script helps diagnose and fix common setup issues

param(
    [switch]$RunDiagnostics,
    [switch]$FixPermissions,
    [switch]$CleanTemp,
    [switch]$ResetPackageManagers,
    [string]$LogPath = "$env:TEMP\setup-windows-dev.log"
)

Write-Host "🛠️  Windows Setup Error Recovery Tool" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan

# Function to check Windows environment
function Test-WindowsEnvironment {
    Write-Host "🔍 Checking Windows Environment..." -ForegroundColor Yellow
    
    # OS Version
    $osVersion = [System.Environment]::OSVersion.Version
    Write-Host "OS Version: Windows $($osVersion.Major).$($osVersion.Minor) Build $($osVersion.Build)" -ForegroundColor White
    
    # PowerShell Version
    Write-Host "PowerShell Version: $($PSVersionTable.PSVersion)" -ForegroundColor White
    
    # Execution Policy
    $execPolicy = Get-ExecutionPolicy
    Write-Host "Execution Policy: $execPolicy" -ForegroundColor White
    if ($execPolicy -eq "Restricted") {
        Write-Host "❌ Execution Policy is too restrictive" -ForegroundColor Red
        Write-Host "💡 Run: Set-ExecutionPolicy RemoteSigned -Scope CurrentUser" -ForegroundColor Yellow
    }
    
    # Administrator Check
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    $isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    
    if ($isAdmin) {
        Write-Host "✅ Running as Administrator" -ForegroundColor Green
    } else {
        Write-Host "⚠️  Not running as Administrator" -ForegroundColor Yellow
    }
    
    # Internet Connection
    try {
        $testConnection = Test-NetConnection -ComputerName "google.com" -Port 443 -InformationLevel Quiet
        if ($testConnection) {
            Write-Host "✅ Internet connection available" -ForegroundColor Green
        } else {
            Write-Host "❌ Internet connection failed" -ForegroundColor Red
        }
    } catch {
        Write-Host "❌ Network test failed: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    # Available disk space
    $systemDrive = Get-WmiObject -Class Win32_LogicalDisk | Where-Object { $_.DeviceID -eq $env:SystemDrive }
    $freeSpaceGB = [math]::Round($systemDrive.FreeSpace / 1GB, 2)
    Write-Host "Available Space on $($env:SystemDrive): $freeSpaceGB GB" -ForegroundColor White
    
    if ($freeSpaceGB -lt 5) {
        Write-Host "⚠️  Low disk space may cause installation failures" -ForegroundColor Yellow
    }
}

# Function to diagnose package manager issues
function Test-PackageManagers {
    Write-Host "`n🔍 Checking Package Managers..." -ForegroundColor Yellow
    
    # Check Winget
    try {
        $wingetCmd = Get-Command winget -ErrorAction SilentlyContinue
        if ($wingetCmd) {
            $wingetVersion = & winget --version 2>$null
            Write-Host "✅ Winget found: $wingetVersion" -ForegroundColor Green
            
            # Test winget functionality
            try {
                & winget source list 2>$null | Out-Null
                Write-Host "✅ Winget sources accessible" -ForegroundColor Green
            } catch {
                Write-Host "❌ Winget sources not accessible" -ForegroundColor Red
            }
        } else {
            Write-Host "❌ Winget not found" -ForegroundColor Red
            Write-Host "💡 Install App Installer from Microsoft Store" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "❌ Winget check failed: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    # Check Chocolatey
    try {
        $chocoCmd = Get-Command choco -ErrorAction SilentlyContinue
        if ($chocoCmd) {
            $chocoVersion = & choco --version 2>$null
            Write-Host "✅ Chocolatey found: $chocoVersion" -ForegroundColor Green
            
            # Test choco functionality
            try {
                & choco source list 2>$null | Out-Null
                Write-Host "✅ Chocolatey sources accessible" -ForegroundColor Green
            } catch {
                Write-Host "❌ Chocolatey sources not accessible" -ForegroundColor Red
            }
        } else {
            Write-Host "❌ Chocolatey not found" -ForegroundColor Red
            Write-Host "💡 Run installation script to install Chocolatey" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "❌ Chocolatey check failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# Function to check installed software
function Test-InstalledSoftware {
    Write-Host "`n🔍 Checking Installed Software..." -ForegroundColor Yellow
    
    $softwareChecks = @(
        @{ Name = "Microsoft PowerToys"; Commands = @("PowerToys") },
        @{ Name = "7-Zip"; Commands = @("7z") },
        @{ Name = "WinRAR"; Commands = @("winrar") },
        @{ Name = "Mozilla Firefox"; Commands = @("firefox") },
        @{ Name = "Google Chrome"; Commands = @("chrome", "google-chrome") },
        @{ Name = "Brave Browser"; Commands = @("brave") },
        @{ Name = "Opera Browser"; Commands = @("opera") },
        @{ Name = "Visual Studio Code"; Commands = @("code") },
        @{ Name = "Python"; Commands = @("python", "py") }
    )
    
    foreach ($software in $softwareChecks) {
        $found = $false
        foreach ($cmd in $software.Commands) {
            $command = Get-Command $cmd -ErrorAction SilentlyContinue
            if ($command) {
                Write-Host "✅ $($software.Name) found: $($command.Source)" -ForegroundColor Green
                $found = $true
                break
            }
        }
        
        if (-not $found) {
            Write-Host "❌ $($software.Name) not found" -ForegroundColor Red
        }
    }
}

# Function to fix common permission issues
function Repair-Permissions {
    if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host "❌ Administrator privileges required for permission repair" -ForegroundColor Red
        return
    }
    
    Write-Host "`n🔧 Repairing common permission issues..." -ForegroundColor Yellow
    
    try {
        # Fix AppData permissions
        $appDataPath = $env:APPDATA
        Write-Host "Fixing permissions for: $appDataPath" -ForegroundColor Gray
        icacls $appDataPath /grant "$env:USERNAME:(F)" /T /Q 2>$null
        
        # Fix LocalAppData permissions  
        $localAppDataPath = $env:LOCALAPPDATA
        Write-Host "Fixing permissions for: $localAppDataPath" -ForegroundColor Gray
        icacls $localAppDataPath /grant "$env:USERNAME:(F)" /T /Q 2>$null
        
        # Fix Temp permissions
        $tempPath = $env:TEMP
        Write-Host "Fixing permissions for: $tempPath" -ForegroundColor Gray
        icacls $tempPath /grant "$env:USERNAME:(F)" /T /Q 2>$null
        
        Write-Host "✅ Permission repair completed" -ForegroundColor Green
    }
    catch {
        Write-Host "❌ Permission repair failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# Function to clean temporary files
function Clear-TemporaryFiles {
    Write-Host "`n🧹 Cleaning temporary files..." -ForegroundColor Yellow
    
    $cleanupPaths = @(
        "$env:TEMP\*",
        "$env:LOCALAPPDATA\Temp\*",
        "$env:APPDATA\Local\Temp\*"
    )
    
    foreach ($path in $cleanupPaths) {
        try {
            $items = Get-ChildItem -Path $path -ErrorAction SilentlyContinue
            if ($items) {
                $items | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                Write-Host "✅ Cleaned: $path" -ForegroundColor Green
            }
        }
        catch {
            Write-Host "⚠️  Could not clean: $path" -ForegroundColor Yellow
        }
    }
}

# Function to reset package managers
function Reset-PackageManagers {
    Write-Host "`n🔄 Resetting package managers..." -ForegroundColor Yellow
    
    # Reset Winget sources
    try {
        if (Get-Command winget -ErrorAction SilentlyContinue) {
            Write-Host "Resetting Winget sources..." -ForegroundColor Gray
            & winget source reset --force 2>$null
            Write-Host "✅ Winget sources reset" -ForegroundColor Green
        }
    }
    catch {
        Write-Host "⚠️  Could not reset Winget sources" -ForegroundColor Yellow
    }
    
    # Reset Chocolatey sources
    try {
        if (Get-Command choco -ErrorAction SilentlyContinue) {
            Write-Host "Resetting Chocolatey sources..." -ForegroundColor Gray
            & choco source list 2>$null | Out-Null
            Write-Host "✅ Chocolatey sources verified" -ForegroundColor Green
        }
    }
    catch {
        Write-Host "⚠️  Could not verify Chocolatey sources" -ForegroundColor Yellow
    }
}

# Function to show log analysis
function Show-LogAnalysis {
    if (Test-Path $LogPath) {
        Write-Host "`n📋 Log Analysis ($LogPath):" -ForegroundColor Yellow
        
        $logContent = Get-Content $LogPath -ErrorAction SilentlyContinue
        
        # Count errors and successes
        $errorLines = $logContent | Where-Object { $_ -match "\[ERROR\]" }
        $successLines = $logContent | Where-Object { $_ -match "\[SUCCESS\]" }
        
        Write-Host "Errors found: $($errorLines.Count)" -ForegroundColor Red
        Write-Host "Successes found: $($successLines.Count)" -ForegroundColor Green
        
        # Show recent errors
        if ($errorLines) {
            Write-Host "`nRecent Errors:" -ForegroundColor Red
            $errorLines | Select-Object -Last 5 | ForEach-Object {
                Write-Host "  $_" -ForegroundColor Gray
            }
        }
    } else {
        Write-Host "❌ Log file not found: $LogPath" -ForegroundColor Red
    }
}

# Main execution
Write-Host ""

if ($RunDiagnostics) {
    Test-WindowsEnvironment
    Test-PackageManagers
    Test-InstalledSoftware
    Show-LogAnalysis
}

if ($FixPermissions) {
    Repair-Permissions
}

if ($CleanTemp) {
    Clear-TemporaryFiles
}

if ($ResetPackageManagers) {
    Reset-PackageManagers
}

# If no specific action, run basic diagnostics
if (-not $RunDiagnostics -and -not $FixPermissions -and -not $CleanTemp -and -not $ResetPackageManagers) {
    Write-Host "🔍 Running basic diagnostics..." -ForegroundColor Cyan
    Test-WindowsEnvironment
    Test-PackageManagers
    Test-InstalledSoftware
    
    Write-Host "`n💡 Available recovery options:" -ForegroundColor Yellow
    Write-Host "  -RunDiagnostics        Run comprehensive diagnostics" -ForegroundColor White
    Write-Host "  -FixPermissions        Fix common permission issues (requires admin)" -ForegroundColor White
    Write-Host "  -CleanTemp             Clean temporary files" -ForegroundColor White  
    Write-Host "  -ResetPackageManagers  Reset package manager sources" -ForegroundColor White
    Write-Host "`nExample: .\recovery.ps1 -FixPermissions -CleanTemp" -ForegroundColor Gray
}

Write-Host "`n✅ Recovery tool completed" -ForegroundColor Green