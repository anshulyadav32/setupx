# Windows Development Environment Setup Script
# This script installs essential development tools and browsers
# Run as Administrator for best results

param(
    [switch]$Force,
    [switch]$SkipReboot,
    [string]$LogPath = "$env:TEMP\setup-windows-dev.log"
)

# Set error action preference
$ErrorActionPreference = "Continue"
$WarningPreference = "Continue"

# Initialize logging
$Global:LogFile = $LogPath
$Global:ErrorCount = 0
$Global:SuccessCount = 0

Write-Host "🚀 Windows Development Environment Setup" -ForegroundColor Cyan
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host "📝 Log file: $LogFile" -ForegroundColor Gray

# Logging and error handling functions
function Write-Log {
    param(
        [string]$Message,
        [string]$Level = "INFO",
        [ConsoleColor]$Color = "White"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Level] $Message"
    
    # Write to console with color
    Write-Host $Message -ForegroundColor $Color
    
    # Write to log file
    try {
        $logEntry | Out-File -FilePath $Global:LogFile -Append -Encoding UTF8
    }
    catch {
        Write-Host "⚠️  Warning: Could not write to log file: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

function Write-Success {
    param([string]$Message)
    Write-Log -Message "✅ $Message" -Level "SUCCESS" -Color Green
    $Global:SuccessCount++
}

function Write-Error {
    param([string]$Message, [string]$Details = "")
    $fullMessage = "❌ $Message"
    if ($Details) { $fullMessage += " | Details: $Details" }
    Write-Log -Message $fullMessage -Level "ERROR" -Color Red
    $Global:ErrorCount++
}

function Write-Warning {
    param([string]$Message)
    Write-Log -Message "⚠️  $Message" -Level "WARNING" -Color Yellow
}

function Invoke-WithRetry {
    param(
        [scriptblock]$ScriptBlock,
        [int]$MaxAttempts = 3,
        [int]$DelaySeconds = 2,
        [string]$OperationName = "Operation"
    )
    
    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        try {
            Write-Log -Message "🔄 Attempting $OperationName (Attempt $attempt/$MaxAttempts)" -Color Yellow
            $result = & $ScriptBlock
            Write-Success "$OperationName completed successfully"
            return $result
        }
        catch {
            $errorMessage = $_.Exception.Message
            if ($attempt -eq $MaxAttempts) {
                Write-Error "$OperationName failed after $MaxAttempts attempts" $errorMessage
                throw $_
            } else {
                Write-Warning "$OperationName failed on attempt $attempt. Retrying in $DelaySeconds seconds... Error: $errorMessage"
                Start-Sleep -Seconds $DelaySeconds
            }
        }
    }
}

function Test-WindowsCompatibility {
    try {
        $osVersion = [System.Environment]::OSVersion.Version
        $buildNumber = (Get-ItemProperty "HKLM:SOFTWARE\Microsoft\Windows NT\CurrentVersion").ReleaseId
        
        Write-Log -Message "🖥️  OS: Windows $($osVersion.Major).$($osVersion.Minor) Build $buildNumber" -Color Cyan
        
        # Check for Windows 10 1709+ or Windows 11
        if ($osVersion.Major -lt 10 -or ($osVersion.Major -eq 10 -and $osVersion.Build -lt 16299)) {
            Write-Error "Windows version not supported. Requires Windows 10 build 16299 (version 1709) or later"
            return $false
        }
        
        Write-Success "Windows version compatibility check passed"
        return $true
    }
    catch {
        Write-Error "Failed to check Windows compatibility" $_.Exception.Message
        return $false
    }
}

function Test-InternetConnection {
    try {
        Write-Log -Message "🌐 Testing internet connection..." -Color Yellow
        $testUrls = @("https://www.google.com", "https://github.com", "https://chocolatey.org")
        
        foreach ($url in $testUrls) {
            try {
                $response = Invoke-WebRequest -Uri $url -Method Head -TimeoutSec 10 -UseBasicParsing
                if ($response.StatusCode -eq 200) {
                    Write-Success "Internet connection test passed"
                    return $true
                }
            }
            catch {
                continue
            }
        }
        
        Write-Error "No internet connection available"
        return $false
    }
    catch {
        Write-Error "Failed to test internet connection" $_.Exception.Message
        return $false
    }
}
# Function to check if running as administrator
function Test-Administrator {
    try {
        $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
        $isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        
        if ($isAdmin) {
            Write-Success "Running with Administrator privileges"
        } else {
            Write-Warning "Not running as Administrator - some installations may fail"
        }
        
        return $isAdmin
    }
    catch {
        Write-Error "Failed to check Administrator status" $_.Exception.Message
        return $false
    }
}

# Function to install or update Winget with enhanced error handling
function Install-Winget {
    Write-Log -Message "📦 Checking Winget installation..." -Color Yellow
    
    try {
        # Test if winget is available
        $wingetPath = Get-Command winget -ErrorAction SilentlyContinue
        if ($wingetPath) {
            $wingetVersion = & $wingetPath --version 2>$null
            Write-Success "Winget is already installed: $wingetVersion"
            return $true
        }
    }
    catch {
        # Continue to installation
    }
    
    Write-Log -Message "❌ Winget not found. Installing..." -Color Red
    
    try {
        return Invoke-WithRetry -OperationName "Winget Installation" -ScriptBlock {
            # Create temp directory
            $tempDir = Join-Path $env:TEMP "WingetInstall"
            if (-not (Test-Path $tempDir)) {
                New-Item -Path $tempDir -ItemType Directory -Force | Out-Null
            }
            
            # Download dependencies
            Write-Log -Message "Downloading Microsoft.VCLibs..." -Color Yellow
            $vcLibsUrl = "https://aka.ms/Microsoft.VCLibs.x64.14.00.Desktop.appx"
            $vcLibsPath = Join-Path $tempDir "Microsoft.VCLibs.x64.14.00.Desktop.appx"
            Invoke-WebRequest -Uri $vcLibsUrl -OutFile $vcLibsPath -TimeoutSec 30
            
            Write-Log -Message "Downloading Microsoft.UI.Xaml..." -Color Yellow
            $uiXamlUrl = "https://github.com/microsoft/microsoft-ui-xaml/releases/download/v2.8.6/Microsoft.UI.Xaml.2.8.x64.appx"
            $uiXamlPath = Join-Path $tempDir "Microsoft.UI.Xaml.2.8.x64.appx"
            Invoke-WebRequest -Uri $uiXamlUrl -OutFile $uiXamlPath -TimeoutSec 30
            
            Write-Log -Message "Downloading App Installer..." -Color Yellow
            $appInstallerUrl = "https://aka.ms/getwinget"
            $appInstallerPath = Join-Path $tempDir "Microsoft.DesktopAppInstaller.msixbundle"
            Invoke-WebRequest -Uri $appInstallerUrl -OutFile $appInstallerPath -TimeoutSec 30
            
            # Install packages
            Write-Log -Message "Installing packages..." -Color Yellow
            Add-AppxPackage $vcLibsPath -ErrorAction Stop
            Add-AppxPackage $uiXamlPath -ErrorAction Stop
            Add-AppxPackage $appInstallerPath -ErrorAction Stop
            
            # Clean up temp files
            Remove-Item $tempDir -Recurse -Force -ErrorAction SilentlyContinue
            
            # Refresh environment
            $env:PATH = [System.Environment]::GetEnvironmentVariable("PATH", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("PATH", "User")
            
            # Verify installation
            Start-Sleep -Seconds 3
            $wingetCmd = Get-Command winget -ErrorAction SilentlyContinue
            if (-not $wingetCmd) {
                throw "Winget command not found after installation"
            }
            
            return $true
        }
    }
    catch {
        Write-Error "Failed to install Winget" $_.Exception.Message
        Write-Log -Message "💡 Try installing 'App Installer' from Microsoft Store manually" -Color Cyan
        return $false
    }
}

# Function to install Chocolatey with enhanced error handling
function Install-Chocolatey {
    Write-Log -Message "🍫 Checking Chocolatey installation..." -Color Yellow
    
    try {
        $chocoCmd = Get-Command choco -ErrorAction SilentlyContinue
        if ($chocoCmd) {
            $chocoVersion = & $chocoCmd --version 2>$null
            Write-Success "Chocolatey is already installed: $chocoVersion"
            return $true
        }
    }
    catch {
        # Continue to installation
    }
    
    Write-Log -Message "❌ Chocolatey not found. Installing..." -Color Red
    
    try {
        return Invoke-WithRetry -OperationName "Chocolatey Installation" -ScriptBlock {
            # Set execution policy temporarily
            $currentPolicy = Get-ExecutionPolicy
            Set-ExecutionPolicy Bypass -Scope Process -Force
            
            # Set security protocol
            [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
            
            # Download and execute installation script
            $installScript = (New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1')
            Invoke-Expression $installScript
            
            # Refresh environment
            $env:PATH = [System.Environment]::GetEnvironmentVariable("PATH", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("PATH", "User")
            
            # Verify installation
            Start-Sleep -Seconds 2
            $chocoCmd = Get-Command choco -ErrorAction SilentlyContinue
            if (-not $chocoCmd) {
                throw "Chocolatey command not found after installation"
            }
            
            # Restore execution policy
            Set-ExecutionPolicy $currentPolicy -Scope Process -Force
            
            return $true
        }
    }
    catch {
        Write-Error "Failed to install Chocolatey" $_.Exception.Message
        return $false
    }
}

# Function to install software using winget with enhanced error handling
function Install-WithWinget {
    param([string]$PackageId, [string]$Name)
    
    Write-Log -Message "📱 Installing $Name via Winget..." -Color Yellow
    
    try {
        # Check if already installed (unless force flag)
        if (-not $Force) {
            $installed = & winget list --id $PackageId --accept-source-agreements 2>$null
            if ($LASTEXITCODE -eq 0 -and $installed -match $PackageId) {
                Write-Success "$Name is already installed (use -Force to reinstall)"
                return $true
            }
        }
        
        return Invoke-WithRetry -OperationName "$Name installation via Winget" -ScriptBlock {
            $arguments = @(
                "install"
                "--id", $PackageId
                "--accept-package-agreements"
                "--accept-source-agreements"
                "--silent"
            )
            
            if ($Force) {
                $arguments += "--force"
            }
            
            Write-Log -Message "Running: winget $($arguments -join ' ')" -Color Gray
            
            $process = Start-Process -FilePath "winget" -ArgumentList $arguments -Wait -PassThru -NoNewWindow -RedirectStandardOutput "$env:TEMP\winget_out.txt" -RedirectStandardError "$env:TEMP\winget_err.txt"
            
            $stdout = Get-Content "$env:TEMP\winget_out.txt" -Raw -ErrorAction SilentlyContinue
            $stderr = Get-Content "$env:TEMP\winget_err.txt" -Raw -ErrorAction SilentlyContinue
            
            if ($process.ExitCode -ne 0) {
                $errorDetails = "Exit code: $($process.ExitCode)"
                if ($stderr) { $errorDetails += " | Error: $stderr" }
                if ($stdout) { $errorDetails += " | Output: $stdout" }
                throw $errorDetails
            }
            
            # Clean up temp files
            Remove-Item "$env:TEMP\winget_out.txt", "$env:TEMP\winget_err.txt" -ErrorAction SilentlyContinue
            
            return $true
        }
    }
    catch {
        Write-Error "Failed to install $Name via Winget" $_.Exception.Message
        return $false
    }
}

# Function to install software using Chocolatey with enhanced error handling 
function Install-WithChocolatey {
    param([string]$PackageName, [string]$Name)
    
    Write-Log -Message "🍫 Installing $Name via Chocolatey..." -Color Yellow
    
    try {
        # Check if already installed (unless force flag)
        if (-not $Force) {
            $installed = & choco list --local-only --exact $PackageName 2>$null
            if ($LASTEXITCODE -eq 0 -and $installed -notmatch "0 packages installed") {
                Write-Success "$Name is already installed (use -Force to reinstall)"
                return $true
            }
        }
        
        return Invoke-WithRetry -OperationName "$Name installation via Chocolatey" -ScriptBlock {
            $arguments = @("install", $PackageName, "-y", "--no-progress")
            
            if ($Force) {
                $arguments += "--force"
            }
            
            Write-Log -Message "Running: choco $($arguments -join ' ')" -Color Gray
            
            $process = Start-Process -FilePath "choco" -ArgumentList $arguments -Wait -PassThru -NoNewWindow -RedirectStandardOutput "$env:TEMP\choco_out.txt" -RedirectStandardError "$env:TEMP\choco_err.txt"
            
            $stdout = Get-Content "$env:TEMP\choco_out.txt" -Raw -ErrorAction SilentlyContinue
            $stderr = Get-Content "$env:TEMP\choco_err.txt" -Raw -ErrorAction SilentlyContinue
            
            if ($process.ExitCode -ne 0) {
                $errorDetails = "Exit code: $($process.ExitCode)"
                if ($stderr) { $errorDetails += " | Error: $stderr" }
                if ($stdout) { $errorDetails += " | Output: $stdout" }
                throw $errorDetails
            }
            
            # Clean up temp files
            Remove-Item "$env:TEMP\choco_out.txt", "$env:TEMP\choco_err.txt" -ErrorAction SilentlyContinue
            
            return $true
        }
    }
    catch {
        Write-Error "Failed to install $Name via Chocolatey" $_.Exception.Message
        return $false
    }
}

# Function to verify software installation
function Test-SoftwareInstallation {
    param([string]$SoftwareName, [string[]]$TestCommands)
    
    Write-Log -Message "🔍 Verifying $SoftwareName installation..." -Color Yellow
    
    foreach ($command in $TestCommands) {
        try {
            $testCmd = Get-Command $command -ErrorAction SilentlyContinue
            if ($testCmd) {
                Write-Success "$SoftwareName verification passed ($command found)"
                return $true
            }
        }
        catch {
            continue
        }
    }
    
    Write-Warning "$SoftwareName verification failed - commands not found: $($TestCommands -join ', ')"
    return $false
}

# Main installation process with comprehensive error handling
function Main {
    Write-Log -Message "" -Color White
    Write-Log -Message "Starting Windows Development Environment Setup..." -Color Cyan
    
    try {
        # Initialize log file
        "===== Windows Development Environment Setup Log =====" | Out-File -FilePath $Global:LogFile -Encoding UTF8
        "Start Time: $(Get-Date)" | Out-File -FilePath $Global:LogFile -Append -Encoding UTF8
        "Parameters: Force=$Force, SkipReboot=$SkipReboot" | Out-File -FilePath $Global:LogFile -Append -Encoding UTF8
        "" | Out-File -FilePath $Global:LogFile -Append -Encoding UTF8
        
        # Pre-flight checks
        Write-Log -Message "🔍 Running pre-flight checks..." -Color Cyan
        
        if (-not (Test-WindowsCompatibility)) {
            throw "Windows compatibility check failed"
        }
        
        if (-not (Test-InternetConnection)) {
            throw "Internet connection test failed"
        }
        
        $isAdmin = Test-Administrator
        if (-not $isAdmin) {
            Write-Warning "Some installations may fail without Administrator privileges"
        }
        
        # Install package managers
        Write-Log -Message "📦 Installing package managers..." -Color Cyan
        $wingetInstalled = Install-Winget
        $chocoInstalled = Install-Chocolatey
        
        if (-not $wingetInstalled -and -not $chocoInstalled) {
            throw "Failed to install both package managers. Cannot continue."
        }
        
        Write-Log -Message "" -Color White
        Write-Log -Message "🛠️  Installing Software Packages..." -Color Cyan
        Write-Log -Message "===================================" -Color Cyan
        
        # Define software packages with verification commands
        $packages = @(
            @{
                Name = "Microsoft PowerToys"
                WingetId = "Microsoft.PowerToys"
                ChocolateyName = "powertoys"
                VerifyCommands = @("PowerToys")
            },
            @{
                Name = "7-Zip"
                WingetId = "7zip.7zip"
                ChocolateyName = "7zip"
                VerifyCommands = @("7z")
            },
            @{
                Name = "WinRAR"
                WingetId = "RARLab.WinRAR"
                ChocolateyName = "winrar"
                VerifyCommands = @("winrar")
            },
            @{
                Name = "Mozilla Firefox"
                WingetId = "Mozilla.Firefox"
                ChocolateyName = "firefox"
                VerifyCommands = @("firefox")
            },
            @{
                Name = "Google Chrome"
                WingetId = "Google.Chrome"
                ChocolateyName = "googlechrome"
                VerifyCommands = @("chrome", "google-chrome")
            },
            @{
                Name = "Brave Browser"
                WingetId = "Brave.Brave"
                ChocolateyName = "brave"
                VerifyCommands = @("brave")
            },
            @{
                Name = "Opera Browser"
                WingetId = "Opera.Opera"
                ChocolateyName = "opera"
                VerifyCommands = @("opera")
            },
            @{
                Name = "Visual Studio Code"
                WingetId = "Microsoft.VisualStudioCode"
                ChocolateyName = "vscode"
                VerifyCommands = @("code")
            },
            @{
                Name = "Python (Latest LTS)"
                WingetId = "Python.Python.3.12"
                ChocolateyName = "python"
                VerifyCommands = @("python", "py")
            }
        )
        
        # Install each package with retry logic
        $failedPackages = @()
        
        foreach ($package in $packages) {
            Write-Log -Message "" -Color White
            Write-Log -Message "Installing $($package.Name)..." -Color Magenta
            
            $packageSuccess = $false
            
            # Try Winget first if available
            if ($wingetInstalled -and -not $packageSuccess) {
                try {
                    $packageSuccess = Install-WithWinget -PackageId $package.WingetId -Name $package.Name
                }
                catch {
                    Write-Error "Winget installation failed for $($package.Name)" $_.Exception.Message
                }
            }
            
            # Fallback to Chocolatey if Winget failed
            if ($chocoInstalled -and -not $packageSuccess) {
                try {
                    Write-Log -Message "🔄 Trying Chocolatey as fallback for $($package.Name)..." -Color Yellow
                    $packageSuccess = Install-WithChocolatey -PackageName $package.ChocolateyName -Name $package.Name
                }
                catch {
                    Write-Error "Chocolatey installation failed for $($package.Name)" $_.Exception.Message
                }
            }
            
            # Verify installation
            if ($packageSuccess) {
                Start-Sleep -Seconds 2  # Give time for installation to complete
                $verified = Test-SoftwareInstallation -SoftwareName $package.Name -TestCommands $package.VerifyCommands
                if (-not $verified) {
                    Write-Warning "Installation of $($package.Name) completed but verification failed"
                }
            } else {
                $failedPackages += $package.Name
                Write-Error "All installation methods failed for $($package.Name)"
            }
        }
        
        # Summary and recommendations
        Write-Summary -FailedPackages $failedPackages
        
    }
    catch {
        Write-Error "Critical error during setup" $_.Exception.Message
        Write-Summary -FailedPackages @("CRITICAL_FAILURE")
        exit 1
    }
    finally {
        # Always write completion to log
        "" | Out-File -FilePath $Global:LogFile -Append -Encoding UTF8
        "End Time: $(Get-Date)" | Out-File -FilePath $Global:LogFile -Append -Encoding UTF8
        "Total Successes: $Global:SuccessCount" | Out-File -FilePath $Global:LogFile -Append -Encoding UTF8
        "Total Errors: $Global:ErrorCount" | Out-File -FilePath $Global:LogFile -Append -Encoding UTF8
    }
}

function Write-Summary {
    param([array]$FailedPackages)
    
    Write-Log -Message "" -Color White
    Write-Log -Message "📊 Installation Summary" -Color Cyan
    Write-Log -Message "======================" -Color Cyan
    Write-Log -Message "✅ Successful: $Global:SuccessCount" -Color Green
    Write-Log -Message "❌ Errors: $Global:ErrorCount" -Color Red
    
    if ($FailedPackages -and $FailedPackages.Count -gt 0 -and $FailedPackages[0] -ne "CRITICAL_FAILURE") {
        Write-Log -Message "" -Color White
        Write-Log -Message "❌ Failed Installations:" -Color Red
        foreach ($package in $FailedPackages) {
            Write-Log -Message "  • $package" -Color Red
        }
        
        Write-Log -Message "" -Color White
        Write-Log -Message "🔧 Recovery Options:" -Color Yellow
        Write-Log -Message "1. Run script again with -Force parameter" -Color White
        Write-Log -Message "2. Manual installation commands:" -Color White
        foreach ($package in $FailedPackages) {
            Write-Log -Message "   winget install '$package' or choco install '$package'" -Color Gray
        }
        Write-Log -Message "3. Check log file: $Global:LogFile" -Color White
    }
    elseif ($FailedPackages -and $FailedPackages[0] -eq "CRITICAL_FAILURE") {
        Write-Log -Message "" -Color White
        Write-Log -Message "💥 Critical Failure Recovery:" -Color Red
        Write-Log -Message "1. Check Windows compatibility (Windows 10 1709+ required)" -Color White
        Write-Log -Message "2. Ensure internet connection is stable" -Color White
        Write-Log -Message "3. Run PowerShell as Administrator" -Color White
        Write-Log -Message "4. Check log file for details: $Global:LogFile" -Color White
        Write-Log -Message "5. Try running individual installations manually" -Color White
    }
    else {
        Write-Log -Message "" -Color White
        Write-Log -Message "🎉 All installations completed successfully!" -Color Green
        
        Write-Log -Message "" -Color White
        Write-Log -Message "📋 Installed Software:" -Color Cyan
        Write-Log -Message "  • Microsoft PowerToys" -Color White
        Write-Log -Message "  • 7-Zip" -Color White
        Write-Log -Message "  • WinRAR" -Color White
        Write-Log -Message "  • Mozilla Firefox" -Color White
        Write-Log -Message "  • Google Chrome" -Color White
        Write-Log -Message "  • Brave Browser" -Color White  
        Write-Log -Message "  • Opera Browser" -Color White
        Write-Log -Message "  • Visual Studio Code" -Color White
        Write-Log -Message "  • Python (Latest LTS)" -Color White
        
        Write-Log -Message "" -Color White
        Write-Log -Message "📝 Next Steps:" -Color Cyan
        Write-Log -Message "  1. Restart your terminal to ensure PATH updates take effect" -Color White
        Write-Log -Message "  2. Verify installations:" -Color White
        Write-Log -Message "     python --version" -Color Gray
        Write-Log -Message "     code --version" -Color Gray
        Write-Log -Message "  3. Check browsers are installed and functional" -Color White
        
        # Check if reboot is recommended
        if (-not $SkipReboot) {
            Write-Log -Message "" -Color White
            Write-Log -Message "🔄 Reboot Recommendation:" -Color Yellow
            Write-Log -Message "Some installations may require a system restart to function properly." -Color White
            $choice = Read-Host "Would you like to restart now? (y/n)"
            if ($choice -eq 'y' -or $choice -eq 'Y') {
                Write-Log -Message "🔄 Restarting system in 10 seconds..." -Color Yellow
                Start-Sleep -Seconds 10
                Restart-Computer -Force
            }
        }
    }
    
    Write-Log -Message "" -Color White
    Write-Log -Message "💡 Usage Examples:" -Color Cyan
    Write-Log -Message ".\setup-windows-dev.ps1 -Force          # Force reinstall all packages" -Color Gray
    Write-Log -Message ".\setup-windows-dev.ps1 -SkipReboot     # Skip reboot prompt" -Color Gray
    Write-Log -Message ".\setup-windows-dev.ps1 -LogPath C:\log # Custom log location" -Color Gray
}

# Run the main function
try {
    Main
    
    if ($Global:ErrorCount -eq 0) {
        Write-Log -Message "🎯 Setup completed successfully with no errors!" -Color Green
        exit 0
    } elseif ($Global:ErrorCount -le 2) {
        Write-Log -Message "⚠️  Setup completed with minor issues ($Global:ErrorCount errors)" -Color Yellow
        exit 1
    } else {
        Write-Log -Message "❌ Setup completed with significant issues ($Global:ErrorCount errors)" -Color Red
        exit 2
    }
}
catch {
    Write-Log -Message "💥 CRITICAL ERROR: $($_.Exception.Message)" -Color Red
    Write-Log -Message "📋 Error Details:" -Color Red
    Write-Log -Message $_.Exception.ToString() -Color Gray
    Write-Log -Message "" -Color White
    Write-Log -Message "🆘 Please check the log file: $Global:LogFile" -Color Yellow
    exit 3
}