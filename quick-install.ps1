# Quick Install - Windows Development Environment Setup
# Run this in PowerShell as Administrator for one-line installation

# Download and execute the setup script directly from GitHub (if hosting online)
# Invoke-RestMethod https://raw.githubusercontent.com/yourusername/setupx/main/setup-windows-dev.ps1 | Invoke-Expression

# Or run locally if you have the files:
Set-ExecutionPolicy Bypass -Scope Process -Force
& "$PSScriptRoot\setup-windows-dev.ps1"