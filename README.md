# Windows Development Environment Setup

Automated installation script for essential development tools and browsers on Windows.

## 📋 What Gets Installed

### Package Managers
- **Winget** (Windows Package Manager)
- **Chocolatey** (Community package manager)

### Browsers  
- **Mozilla Firefox** - Popular open-source browser
- **Google Chrome** - Popular web browser
- **Brave Browser** - Privacy-focused browser
- **Opera Browser** - Feature-rich browser

### System Utilities
- **7-Zip** - Free file archiver
- **WinRAR** - Popular archive manager

### Development Tools
- **Microsoft PowerToys** - Power user utilities for Windows
- **Visual Studio Code** - Modern code editor
- **Python (Latest LTS)** - Python programming language (v3.12)

## ⚡ Quick One-Line Installs

### Git Installation
```powershell
# Option 1: Using Winget (Recommended)
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; winget install --id Git.Git -e --source winget

# Option 2: Using Chocolatey
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; choco install git -y

# Option 3: Install Chocolatey + Git
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1')); choco install git -y
```

### Chocolatey Installation
```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
```

## 🚀 How to Run

### Option 1: Easy Run (Recommended)
Double-click `run-setup.bat` - This will automatically request administrator privileges and run the setup.

### Option 2: PowerShell Direct
1. Open PowerShell as Administrator
2. Navigate to the script directory
3. Run with options:

```powershell
# Basic installation
.\setup-windows-dev.ps1

# Force reinstall all packages
.\setup-windows-dev.ps1 -Force

# Skip reboot prompt
.\setup-windows-dev.ps1 -SkipReboot

# Custom log location
.\setup-windows-dev.ps1 -LogPath "C:\MyLogs\setup.log"

# Combined options
.\setup-windows-dev.ps1 -Force -SkipReboot -LogPath "C:\setup.log"
```

### Option 3: Force Reinstall
To reinstall existing packages:
```powershell
.\setup-windows-dev.ps1 -Force
```

## ⚡ Requirements

- **Windows 10/11** (version 1709 or later)
- **Internet connection** for downloading packages
- **Administrator privileges** (script will request if needed)

## 🛠️ Features

- ✅ **Smart Detection** - Checks if tools are already installed
- ✅ **Dual Package Managers** - Uses both Winget and Chocolatey for maximum compatibility
- ✅ **Fallback Support** - Tries Winget first, falls back to Chocolatey if needed
- ✅ **Advanced Error Handling** - Comprehensive error recovery and retry mechanisms
- ✅ **Detailed Logging** - All operations logged with timestamps and details
- ✅ **Pre-flight Checks** - Windows compatibility and internet connectivity validation
- ✅ **Installation Verification** - Confirms software is properly installed and accessible
- ✅ **Force Reinstall** - Optional parameter to reinstall existing packages
- ✅ **Retry Logic** - Automatically retries failed operations up to 3 times
- ✅ **Recovery Tools** - Built-in diagnostics and repair utilities
- ✅ **Exit Codes** - Machine-readable success/failure status
- ✅ **Colorful Output** - Clear, colorful console feedback

## 📝 After Installation

1. **Restart your terminal** or computer to ensure PATH updates take effect
2. **Verify installations**:
   ```cmd
   python --version
   code --version
   winget --version
   choco --version
   ```

## 🔧 Troubleshooting

### 🆘 Error Recovery Tool
If installations fail, use the recovery tool:
```powershell
# Basic diagnostics
.\recovery.ps1

# Comprehensive diagnostics  
.\recovery.ps1 -RunDiagnostics

# Fix permission issues (run as admin)
.\recovery.ps1 -FixPermissions

# Clean temporary files
.\recovery.ps1 -CleanTemp

# Reset package manager sources
.\recovery.ps1 -ResetPackageManagers
```

### 📋 Log Analysis
Check the detailed log file for troubleshooting:
- **Location**: `$env:TEMP\setup-windows-dev.log`
- **Custom location**: `.\setup-windows-dev.ps1 -LogPath "C:\MyLogs\setup.log"`

### ⚡ Common Issues & Solutions

**Winget installation fails:**
- Ensure Windows 10 v1709+ or Windows 11
- Install "App Installer" from Microsoft Store manually
- Run `.\recovery.ps1 -FixPermissions` as Administrator

**Chocolatey installation fails:**
- Check internet connection
- Verify PowerShell execution policy: `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser`
- Run PowerShell as Administrator

**Individual software fails:**
- Check available disk space (requires ~5GB free)
- Try manual installation:
  ```cmd
  winget install <package-id>
  # or
  choco install <package-name>
  ```

**Permission denied errors:**
- Run `.\recovery.ps1 -FixPermissions` as Administrator
- Ensure antivirus isn't blocking installations

**Network/proxy issues:**
- Configure proxy settings for PowerShell
- Check corporate firewall settings
- Try using mobile hotspot temporarily

## 🎯 Customization

To modify what gets installed, edit the `$packages` array in `setup-windows-dev.ps1`:

```powershell
$packages = @(
    @{
        Name = "Your Software Name"
        WingetId = "Publisher.SoftwareName"
        ChocolateyName = "software-name"
    }
    # Add more packages here...
)
```

## 🤖 Automation & Scripting

### Exit Codes
The script returns specific exit codes for automated environments:
- `0` - Success with no errors
- `1` - Success with minor issues (≤2 errors)
- `2` - Success with significant issues (>2 errors)
- `3` - Critical failure

### Batch/Automated Usage
```batch
REM Check if setup succeeded
.\setup-windows-dev.ps1 -SkipReboot
if %ERRORLEVEL% LEQ 1 (
    echo Setup completed successfully
) else (
    echo Setup failed with error code %ERRORLEVEL%
    exit /b %ERRORLEVEL%
)
```

### Silent Installation
```powershell
# Run silently with all defaults
.\setup-windows-dev.ps1 -SkipReboot -LogPath "C:\setup.log" 2>$null
```

## 📞 Support

If you encounter issues:
1. **Run diagnostics**: `.\recovery.ps1 -RunDiagnostics`
2. **Check logs**: Review `$env:TEMP\setup-windows-dev.log`
3. **Try recovery**: `.\recovery.ps1 -FixPermissions -CleanTemp`
4. **Manual fallback**: Install individual packages using winget/choco
5. **System requirements**: Ensure Windows 10 1709+ and stable internet

## 📦 Package List

Current packages installed by the script:
- **Microsoft PowerToys** - `Microsoft.PowerToys`
- **7-Zip** - `7zip.7zip`
- **WinRAR** - `RARLab.WinRAR`
- **Mozilla Firefox** - `Mozilla.Firefox`
- **Google Chrome** - `Google.Chrome`
- **Brave Browser** - `Brave.Brave`
- **Opera Browser** - `Opera.Opera`
- **Visual Studio Code** - `Microsoft.VisualStudioCode`  
- **Python 3.12** (Latest LTS) - `Python.Python.3.12`

## 🏷️ Version Notes

- **Python**: Installs Python 3.12 (latest LTS at time of creation)
- **Browsers**: Installs latest stable versions
- **VS Code**: Installs latest stable version with system PATH integration
- **Log Retention**: Logs are preserved across runs for troubleshooting

---

**Created with ❤️ for Windows developers**  
**Enhanced with comprehensive error handling and recovery tools**