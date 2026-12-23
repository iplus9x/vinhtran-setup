# ============================================================
#                    VINHTRAN SETUP
#             WINDOWS 10 / WINDOWS 11 - X64
#                  POWERSHELL 5.1+
# ============================================================

Clear-Host
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# ---------------- ADMIN CHECK & AUTO-ELEVATION --------------

function Test-Administrator {
    $Identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $Principal = New-Object Security.Principal.WindowsPrincipal($Identity)
    return $Principal.IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )
}

if (!(Test-Administrator)) {
    if ($PSCommandPath) {
        Write-Host '  > Requesting Administrator privileges...' -ForegroundColor Yellow
        Start-Process -FilePath 'powershell.exe' `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" `
            -Verb RunAs
        exit
    }
    else {
        Write-Host ''
        Write-Host '  [ERROR] Please run PowerShell as Administrator.' -ForegroundColor Red
        Write-Host ''
        Read-Host 'Press Enter to exit'
        exit 1
    }
}

# ---------------- CONFIGURATION -----------------------------

$AppList = @(
    [PSCustomObject]@{
        Number          = 1
        Name            = 'CaiDatFont'
        Id              = 'FONT_CUSTOM'
        RegistryPattern = $null
        ExePaths        = @()
    }
    [PSCustomObject]@{
        Number          = 2
        Name            = 'Google Chrome'
        Id              = 'Google.Chrome'
        RegistryPattern = '^Google Chrome(\s+\d|\s*\(|$)'
        ExePaths        = @(
            "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
            "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
            "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
        )
    }
    [PSCustomObject]@{
        Number          = 3
        Name            = 'K-Lite Codec Pack Standard'
        Id              = 'CodecGuide.K-LiteCodecPack.Standard'
        RegistryPattern = '^K-Lite Codec Pack'
        ExePaths        = @(
            "${env:ProgramFiles(x86)}\K-Lite Codec Pack\MPC-HC64\mpc-hc64.exe",
            "$env:ProgramFiles\K-Lite Codec Pack\MPC-HC64\mpc-hc64.exe"
        )
    }
    [PSCustomObject]@{
        Number          = 4
        Name            = 'PicView'
        Id              = 'Ruben2776.PicView'
        RegistryPattern = '^PicView(\s|$)'
        ExePaths        = @(
            "$env:ProgramFiles\PicView\PicView.exe",
            "${env:ProgramFiles(x86)}\PicView\PicView.exe",
            "$env:LOCALAPPDATA\Programs\PicView\PicView.exe",
            "$env:LOCALAPPDATA\PicView\PicView.exe"
        )
    }
    [PSCustomObject]@{
        Number          = 5
        Name            = 'SumatraPDF'
        Id              = 'SumatraPDF.SumatraPDF'
        RegistryPattern = '^SumatraPDF(\s|$)'
        ExePaths        = @(
            "$env:ProgramFiles\SumatraPDF\SumatraPDF.exe",
            "${env:ProgramFiles(x86)}\SumatraPDF\SumatraPDF.exe",
            "$env:LOCALAPPDATA\SumatraPDF\SumatraPDF.exe"
        )
    }
    [PSCustomObject]@{
        Number          = 6
        Name            = 'UniKey'
        Id              = 'UniKey.UniKey'
        RegistryPattern = '^UniKey(\s|$)'
        ExePaths        = @(
            "$env:ProgramFiles\UniKey\UniKeyNT.exe",
            "${env:ProgramFiles(x86)}\UniKey\UniKeyNT.exe",
            "$env:LOCALAPPDATA\UniKey\UniKeyNT.exe",
            "$env:LOCALAPPDATA\Programs\UniKey\UniKeyNT.exe",
            "$env:SystemDrive\UniKey\UniKeyNT.exe"
        )
    }
    [PSCustomObject]@{
        Number          = 7
        Name            = 'WinRAR'
        Id              = 'RARLab.WinRAR'
        RegistryPattern = '^WinRAR(\s|$)'
        ExePaths        = @(
            "$env:ProgramFiles\WinRAR\WinRAR.exe",
            "${env:ProgramFiles(x86)}\WinRAR\WinRAR.exe"
        )
    }
    [PSCustomObject]@{
        Number          = 8
        Name            = 'Zalo'
        Id              = 'VNGCorp.Zalo'
        RegistryPattern = '^Zalo(\s|$)'
        ExePaths        = @(
            "$env:LOCALAPPDATA\Programs\Zalo\Zalo.exe",
            "$env:ProgramFiles\Zalo\Zalo.exe",
            "${env:ProgramFiles(x86)}\Zalo\Zalo.exe"
        )
    }
)

$FontDownloadUrl = 'https://github.com/iplus9x/vinhtran-setup/releases/download/v1.0/caidatfont.exe'
$FontExpectedSha256 = '3732f48756c813da56afb615bcdca351df5731c665ce979bcdbf2bd4603cd66f'

$WorkFolder = Join-Path $env:TEMP 'VINHTRAN_SETUP'
$FontInstaller = Join-Path $WorkFolder 'caidatfont.exe'

$LogFolder = Join-Path $env:ProgramData 'VINHTRAN_SETUP'
$LogFile = Join-Path $LogFolder 'VINHTRAN_SETUP.log'

$script:WingetPath = $null
$script:Results = @()

# ---------------- LOGGING -----------------------------------

New-Item -ItemType Directory -Path $LogFolder -Force | Out-Null

function Write-Log {
    param(
        [string]$Message,
        [string]$Level = 'INFO'
    )

    $Line = '[{0}] [{1}] {2}' -f `
        (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message

    Add-Content -LiteralPath $LogFile -Value $Line -Encoding UTF8
}

function Show-Status {
    param([string]$Message)

    Write-Host ''
    Write-Host ('  > ' + $Message) -ForegroundColor Cyan
}

function Add-Result {
    param(
        [string]$Name,
        [string]$Status,
        [string]$Detail = ''
    )

    $script:Results += [PSCustomObject]@{
        Name   = $Name
        Status = $Status
        Detail = $Detail
    }

    Write-Log "$Name | $Status | $Detail"
}

# ---------------- FIND WINGET --------------------------------

function Find-WinGet {

    $Command = Get-Command winget.exe -ErrorAction SilentlyContinue

    if ($Command) {
        $Candidates = @($Command.Source)
    }
    else {
        $Candidates = @()
    }

    $Candidates += Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'

    foreach ($Candidate in ($Candidates | Select-Object -Unique)) {

        if (!(Test-Path $Candidate)) {
            continue
        }

        try {
            $Output = & $Candidate --version 2>&1
            $Code = $LASTEXITCODE

            if ($Code -eq 0 -and "$Output" -match 'v?\d+\.\d+') {
                $script:WingetPath = $Candidate
                Write-Log "WinGet found: $Candidate | $Output"
                return $true
            }
        }
        catch {
            Write-Log "WinGet candidate failed: $Candidate" 'WARNING'
        }
    }

    $script:WingetPath = $null
    return $false
}

# ---------------- REPAIR / INSTALL WINGET -------------------

function Install-WinGet {

    Show-Status 'Checking WinGet...'

    if (Find-WinGet) {
        Show-Status "WinGet is ready: $(& $script:WingetPath --version)"
        return $true
    }

    Show-Status 'WinGet is missing. Checking App Installer...'

    # Register existing App Installer for current user.
    try {
        Add-AppxPackage -RegisterByFamilyName `
            -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe `
            -ErrorAction Stop

        Start-Sleep -Seconds 3

        if (Find-WinGet) {
            Write-Log 'WinGet restored by App Installer registration.'
            return $true
        }
    }
    catch {
        Write-Log "App Installer registration: $($_.Exception.Message)" 'WARNING'
    }

    # Check whether App Installer exists.
    $Package = Get-AppxPackage -Name Microsoft.DesktopAppInstaller `
        -ErrorAction SilentlyContinue |
        Sort-Object Version -Descending |
        Select-Object -First 1

    if ($Package -and $Package.InstallLocation) {

        $Manifest = Join-Path $Package.InstallLocation 'AppxManifest.xml'

        if (Test-Path $Manifest) {

            Show-Status 'Repairing App Installer registration...'

            try {
                Add-AppxPackage -DisableDevelopmentMode `
                    -Register $Manifest -ErrorAction Stop
            }
            catch {
                Write-Log "Manifest registration: $($_.Exception.Message)" 'WARNING'
            }
        }
    }

    Start-Sleep -Seconds 3

    if (Find-WinGet) {
        Write-Log 'WinGet restored after registration.'
        return $true
    }

    # Repair / install using Microsoft's official PowerShell module.
    Show-Status 'Preparing official Microsoft WinGet repair module...'

    try {
        [Net.ServicePointManager]::SecurityProtocol = `
            [Net.SecurityProtocolType]::Tls12

        if (!(Get-PackageProvider -Name NuGet -ErrorAction SilentlyContinue)) {
            Install-PackageProvider -Name NuGet `
                -MinimumVersion 2.8.5.201 `
                -Force -Scope CurrentUser | Out-Null
        }

        $PSGallery = Get-PSRepository -Name PSGallery `
            -ErrorAction SilentlyContinue

        if (!$PSGallery) {
            Register-PSRepository -Default -ErrorAction Stop
        }

        Set-PSRepository -Name PSGallery `
            -InstallationPolicy Trusted -ErrorAction Stop

        Install-Module -Name Microsoft.WinGet.Client `
            -Repository PSGallery `
            -Scope CurrentUser `
            -Force `
            -AllowClobber `
            -ErrorAction Stop

        Import-Module Microsoft.WinGet.Client -Force -ErrorAction Stop

        Show-Status 'Installing or repairing WinGet...'

        Repair-WinGetPackageManager -Force -Latest -AllUsers -ErrorAction Stop

        Start-Sleep -Seconds 5
    }
    catch {
        Write-Log "Microsoft WinGet repair failed: $($_.Exception.Message)" 'ERROR'

        throw "Unable to install or repair WinGet. $($_.Exception.Message)"
    }

    # Register App Installer again after repair.
    try {
        Add-AppxPackage -RegisterByFamilyName `
            -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe `
            -ErrorAction Stop
    }
    catch {
        Write-Log "Final App Installer registration: $($_.Exception.Message)" 'WARNING'
    }

    Start-Sleep -Seconds 5

    if (!(Find-WinGet)) {
        throw 'WinGet installation completed but winget.exe is still unavailable. Please sign out and sign in again, then retry.'
    }

    Show-Status "WinGet installed successfully: $(& $script:WingetPath --version)"

    Write-Log 'WinGet installation and verification successful.'

    return $true
}

# ---------------- SYSTEM CHECK ------------------------------

function Initialize-System {

    Show-Status 'Checking Windows environment...'

    $OS = Get-CimInstance Win32_OperatingSystem

    if ($OS.Caption -notmatch 'Windows 10|Windows 11') {
        throw 'This script supports Windows 10 and Windows 11 only.'
    }

    if (![Environment]::Is64BitOperatingSystem) {
        throw '64-bit Windows is required.'
    }

    if ([version]$OS.Version -lt [version]'10.0.17763') {
        throw 'Windows build 17763 or later is required for WinGet.'
    }

    if (!(Test-Administrator)) {
        throw 'Please run PowerShell as Administrator.'
    }

    Write-Log "Operating System: $($OS.Caption)"
    Write-Log "Windows Version: $($OS.Version)"

    Install-WinGet | Out-Null

    Show-Status 'Checking Internet connection...'

    $InternetOK = $false

    foreach ($HostName in @('www.microsoft.com','github.com')) {

        try {
            $Connection = Test-NetConnection `
                -ComputerName $HostName `
                -Port 443 `
                -WarningAction SilentlyContinue

            if ($Connection.TcpTestSucceeded) {
                $InternetOK = $true
                break
            }
        }
        catch {}
    }

    if (!$InternetOK) {
        throw 'Internet connection is unavailable.'
    }

    Show-Status 'Checking WinGet sources...'

    $SourceResult = & $script:WingetPath source update `
        --disable-interactivity 2>&1

    $SourceCode = $LASTEXITCODE

    foreach ($Line in $SourceResult) {
        Write-Log "SOURCE: $Line"
    }

    if ($SourceCode -ne 0) {
        Write-Log "WinGet source update returned: $SourceCode" 'WARNING'
    }

    Write-Log "WinGet ready: $(& $script:WingetPath --version)"
}

# ---------------- WINGET COMMAND -----------------------------

function Invoke-Winget {

    param([string[]]$Arguments)

    $Output = @()

    try {
        $Output = @(& $script:WingetPath @Arguments 2>&1)
        $Code = $LASTEXITCODE
    }
    catch {
        $Code = -1
        $Output = @($_.Exception.Message)
    }

    foreach ($Line in $Output) {
        Write-Log "WINGET: $Line"
    }

    return [PSCustomObject]@{
        ExitCode = $Code
        Output   = ($Output | Out-String)
    }
}

# ---------------- FIND UNIKEY EXECUTABLE --------------------

function Find-UniKeyExecutable {

    $Shell = New-Object -ComObject WScript.Shell

    # 1. Check Start Menu shortcuts
    $StartMenuPaths = @(
        [Environment]::GetFolderPath('StartMenu'),
        [Environment]::GetFolderPath('CommonStartMenu')
    )

    foreach ($StartMenu in $StartMenuPaths) {

        if (!$StartMenu -or !(Test-Path -LiteralPath $StartMenu)) {
            continue
        }

        $Links = Get-ChildItem -LiteralPath $StartMenu `
            -Filter '*.lnk' -Recurse -ErrorAction SilentlyContinue

        foreach ($Link in $Links) {
            if ($Link.BaseName -match 'UniKey') {
                try {
                    $Existing = $Shell.CreateShortcut($Link.FullName)
                    if ($Existing.TargetPath -and (Test-Path -LiteralPath $Existing.TargetPath)) {
                        return $Existing.TargetPath
                    }
                }
                catch {}
            }
        }
    }

    # 2. Check common UniKey installation folders
    $CommonPaths = @(
        "$env:ProgramFiles\UniKey\UniKeyNT.exe",
        "${env:ProgramFiles(x86)}\UniKey\UniKeyNT.exe",
        "$env:LOCALAPPDATA\UniKey\UniKeyNT.exe",
        "$env:LOCALAPPDATA\Programs\UniKey\UniKeyNT.exe",
        "$env:SystemDrive\UniKey\UniKeyNT.exe"
    )

    foreach ($Path in $CommonPaths) {
        if ($Path -and (Test-Path -LiteralPath $Path)) {
            return $Path
        }
    }

    # 3. Check WinGet Packages folder
    $WingetPkgRoot = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'
    if (Test-Path -LiteralPath $WingetPkgRoot) {
        $Found = Get-ChildItem -LiteralPath $WingetPkgRoot `
            -Filter 'UniKeyNT.exe' -File -Recurse -ErrorAction SilentlyContinue |
            Select-Object -First 1

        if ($Found) {
            return $Found.FullName
        }
    }

    return $null
}

# ---------------- CHECK INSTALLED PACKAGE -------------------

function Test-WingetInstalled {

    param([string]$PackageId)

    $Check = Invoke-Winget -Arguments @(
        'list',
        '--id', $PackageId,
        '--exact',
        '--accept-source-agreements',
        '--disable-interactivity'
    )

    if ($Check.ExitCode -ne 0) {
        return $false
    }

    $Pattern = '(?i)(?<![A-Za-z0-9_.-])' +
        [Regex]::Escape($PackageId) +
        '(?![A-Za-z0-9_.-])'

    return ($Check.Output -match $Pattern)
}

function Get-InstalledAppInfo {

    param([PSCustomObject]$App)

    # 1. Check known executable paths (fast, catches manual/portable installs)
    if ($App.ExePaths) {
        foreach ($Path in $App.ExePaths) {
            if ($Path -and (Test-Path -LiteralPath $Path)) {
                return [PSCustomObject]@{
                    Installed = $true
                    Source    = "File: $Path"
                }
            }
        }
    }

    # 2. Check Windows Uninstall Registry keys (64-bit, 32-bit, current user)
    if ($App.RegistryPattern) {

        $UninstallRoots = @(
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
            'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
            'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
        )

        foreach ($Root in $UninstallRoots) {

            if (!(Test-Path $Root)) {
                continue
            }

            try {
                $Match = Get-ChildItem -Path $Root -ErrorAction SilentlyContinue |
                    ForEach-Object {
                        Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
                    } |
                    Where-Object {
                        $_.DisplayName -and ($_.DisplayName -match $App.RegistryPattern)
                    } |
                    Select-Object -First 1

                if ($Match) {
                    $Label = if ($Match.DisplayVersion) {
                        "$($Match.DisplayName) ($($Match.DisplayVersion))"
                    }
                    else {
                        $Match.DisplayName
                    }

                    return [PSCustomObject]@{
                        Installed = $true
                        Source    = "Registry: $Label"
                    }
                }
            }
            catch {
                Write-Log "Registry scan warning ($Root): $($_.Exception.Message)" 'WARNING'
            }
        }
    }

    # 3. Extra check for UniKey via Start Menu / WinGet Packages
    if ($App.Id -eq 'UniKey.UniKey') {
        $UniKeyExe = Find-UniKeyExecutable
        if ($UniKeyExe) {
            return [PSCustomObject]@{
                Installed = $true
                Source    = "UniKey: $UniKeyExe"
            }
        }
    }

    # 4. Fallback: check WinGet package list
    if (Test-WingetInstalled -PackageId $App.Id) {
        return [PSCustomObject]@{
            Installed = $true
            Source    = "WinGet: $($App.Id)"
        }
    }

    return [PSCustomObject]@{
        Installed = $false
        Source    = ''
    }
}

# ---------------- INSTALL APP (SKIP IF EXISTS) --------------

function Install-WingetApp {

    param([PSCustomObject]$App)

    Show-Status "Checking $($App.Name)..."

    try {

        $Check = Get-InstalledAppInfo -App $App

        if ($Check.Installed) {
            Write-Host "  [SKIP] $($App.Name) is already installed ($($Check.Source))." -ForegroundColor Yellow
            Add-Result $App.Name 'SKIPPED' "Already installed ($($Check.Source))."
            return
        }

        Show-Status "Installing $($App.Name)..."

        $Install = Invoke-Winget -Arguments @(
            'install',
            '--id', $App.Id,
            '--exact',
            '--source', 'winget',
            '--silent',
            '--accept-package-agreements',
            '--accept-source-agreements',
            '--disable-interactivity'
        )

        if ($Install.ExitCode -eq 0) {

            Start-Sleep -Seconds 2
            $Verify = Get-InstalledAppInfo -App $App

            if ($Verify.Installed) {
                Add-Result $App.Name 'SUCCESS' "Installed and verified ($($Verify.Source))."
            }
            else {
                Add-Result $App.Name 'CHECK' 'Installer returned success but package detection failed.'
            }

            return
        }

        if ($Install.ExitCode -eq -1978335189) {

            $Verify = Get-InstalledAppInfo -App $App

            if ($Verify.Installed) {
                Add-Result $App.Name 'SKIPPED' "Already installed ($($Verify.Source))."
            }
            else {
                Add-Result $App.Name 'FAILED' 'No applicable operation and package not detected.'
            }

            return
        }

        Add-Result $App.Name 'FAILED' "Install exit code: $($Install.ExitCode)"
    }
    catch {
        Add-Result $App.Name 'FAILED' $_.Exception.Message
    }
}

# ---------------- CUSTOM FONT INSTALLER ---------------------

function Install-CustomFont {

    Show-Status 'Preparing CaiDatFont...'

    try {

        New-Item -ItemType Directory -Path $WorkFolder -Force | Out-Null

        if (Test-Path $FontInstaller) {
            Remove-Item $FontInstaller -Force
        }

        [Net.ServicePointManager]::SecurityProtocol = `
            [Net.SecurityProtocolType]::Tls12

        Show-Status 'Downloading CaiDatFont from GitHub...'

        Invoke-WebRequest `
            -Uri $FontDownloadUrl `
            -OutFile $FontInstaller `
            -UseBasicParsing `
            -TimeoutSec 300

        if (!(Test-Path $FontInstaller)) {
            throw 'Downloaded file not found.'
        }

        $File = Get-Item $FontInstaller

        if ($File.Length -lt 1000000) {
            throw 'Downloaded file is too small or invalid.'
        }

        # Verify PE header (MZ)
        $Stream = [System.IO.File]::OpenRead($FontInstaller)

        try {
            $Header = New-Object byte[] 2
            [void]$Stream.Read($Header,0,2)
        }
        finally {
            $Stream.Dispose()
        }

        if ($Header[0] -ne 0x4D -or $Header[1] -ne 0x5A) {
            throw 'Downloaded file is not a valid Windows executable.'
        }

        # Verify SHA-256 checksum
        $ActualHash = (Get-FileHash -Path $FontInstaller -Algorithm SHA256).Hash

        if ($ActualHash -ne $FontExpectedSha256) {
            throw "SHA-256 mismatch. Expected: $FontExpectedSha256 | Actual: $ActualHash"
        }

        Write-Log "CaiDatFont size: $($File.Length)"
        Write-Log "CaiDatFont SHA-256 verified: $ActualHash"

        Show-Status 'Running CaiDatFont...'

        Write-Host '  Complete the installer window before continuing.' -ForegroundColor Yellow

        $Process = Start-Process `
            -FilePath $FontInstaller `
            -PassThru `
            -Wait

        if ($Process.ExitCode -eq 0) {
            Add-Result 'CaiDatFont' 'CHECK' 'Installer exited with code 0. Please verify installed fonts.'
        }
        else {
            Add-Result 'CaiDatFont' 'CHECK' "Installer exit code: $($Process.ExitCode). Verify manually."
        }
    }
    catch {
        Add-Result 'CaiDatFont' 'FAILED' $_.Exception.Message
    }
    finally {
        if (Test-Path $FontInstaller) {
            Remove-Item $FontInstaller -Force -ErrorAction SilentlyContinue
        }
    }
}

# ---------------- UNIKEY DESKTOP SHORTCUT -------------------

function Create-UniKeyShortcut {

    Show-Status 'Checking UniKey Desktop shortcut...'

    try {

        $Desktop = [Environment]::GetFolderPath('Desktop')

        if (!$Desktop -or !(Test-Path $Desktop)) {
            throw 'Desktop folder not found.'
        }

        $ShortcutPath = Join-Path $Desktop 'UniKey.lnk'

        if (Test-Path -LiteralPath $ShortcutPath) {
            Add-Result 'UniKey Shortcut' 'SKIPPED' 'Desktop shortcut already exists.'
            return
        }

        $ExePath = Find-UniKeyExecutable

        if (!$ExePath -or !(Test-Path -LiteralPath $ExePath)) {
            throw 'UniKeyNT.exe could not be located.'
        }

        $Shell = New-Object -ComObject WScript.Shell
        $Shortcut = $Shell.CreateShortcut($ShortcutPath)
        $Shortcut.TargetPath = $ExePath
        $Shortcut.WorkingDirectory = Split-Path $ExePath
        $Shortcut.Description = 'UniKey Vietnamese Keyboard'
        $Shortcut.Save()

        Add-Result 'UniKey Shortcut' 'SUCCESS' $ExePath
    }
    catch {
        Add-Result 'UniKey Shortcut' 'FAILED' $_.Exception.Message
    }
}

# ---------------- MENU ---------------------------------------

function Show-MainMenu {

    Clear-Host

    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host '                      VINHTRAN SETUP' -ForegroundColor White
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ''

    foreach ($App in $AppList) {
        Write-Host ('  [{0}] {1}' -f $App.Number,$App.Name) -ForegroundColor White
    }

    Write-Host ''
    Write-Host '  [A] INSTALL ALL APPLICATIONS' -ForegroundColor Green
    Write-Host '  [0] EXIT' -ForegroundColor Red
    Write-Host ''
    Write-Host '------------------------------------------------------------' -ForegroundColor DarkGray
    Write-Host '  VINHTRAN TECHNOLOGY' -ForegroundColor DarkGray
    Write-Host '------------------------------------------------------------' -ForegroundColor DarkGray
}

# ---------------- RUN SELECTED APPS --------------------------

function Run-SelectedApps {

    param([array]$Selection)

    $script:Results = @()

    Clear-Host

    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host '                      VINHTRAN SETUP' -ForegroundColor White
    Write-Host '============================================================' -ForegroundColor Cyan

    try {
        Initialize-System
    }
    catch {
        Write-Host ''
        Write-Host ('SYSTEM CHECK FAILED: ' + $_.Exception.Message) -ForegroundColor Red
        Write-Log $_.Exception.Message 'ERROR'
        Write-Host ''
        Read-Host 'Press Enter to return to menu'
        return
    }

    foreach ($App in $Selection) {

        if ($App.Id -eq 'FONT_CUSTOM') {
            Install-CustomFont
        }
        else {
            Install-WingetApp -App $App
        }
    }

    $UniKeyApp = $Selection |
        Where-Object { $_.Id -eq 'UniKey.UniKey' } |
        Select-Object -First 1

    if ($UniKeyApp) {

        $UniKeyCheck = Get-InstalledAppInfo -App $UniKeyApp

        if ($UniKeyCheck.Installed) {
            Create-UniKeyShortcut
        }
        else {
            Add-Result 'UniKey Shortcut' 'SKIPPED' 'UniKey installation not verified.'
        }
    }

    # ---------------- FINAL REPORT ----------------------------

    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host '                    INSTALLATION REPORT' -ForegroundColor White
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ''

    foreach ($Result in $script:Results) {

        $Color = switch ($Result.Status) {
            'SUCCESS' { 'Green' }
            'SKIPPED' { 'Yellow' }
            'CHECK'   { 'Cyan' }
            default   { 'Red' }
        }

        Write-Host "  [$($Result.Status)] $($Result.Name)" -ForegroundColor $Color

        if ($Result.Detail) {
            Write-Host "         $($Result.Detail)" -ForegroundColor DarkGray
        }
    }

    $SuccessCount = @(
        $script:Results | Where-Object { $_.Status -eq 'SUCCESS' }
    ).Count

    $SkippedCount = @(
        $script:Results | Where-Object { $_.Status -eq 'SKIPPED' }
    ).Count

    $CheckCount = @(
        $script:Results | Where-Object { $_.Status -eq 'CHECK' }
    ).Count

    $FailureCount = @(
        $script:Results | Where-Object { $_.Status -eq 'FAILED' }
    ).Count

    Write-Host ''
    Write-Host '------------------------------------------------------------' -ForegroundColor DarkGray
    Write-Host "  Successful: $SuccessCount | Skipped: $SkippedCount | Needs checking: $CheckCount | Failed: $FailureCount" -ForegroundColor White
    Write-Host ''
    Write-Host "  Log: $LogFile" -ForegroundColor DarkGray
    Write-Host '------------------------------------------------------------' -ForegroundColor DarkGray

    Write-Log "Finished. Successful=$SuccessCount; Skipped=$SkippedCount; Check=$CheckCount; Failed=$FailureCount"

    Write-Host ''
    Read-Host 'Press Enter to return to menu'
}

# ---------------- MAIN LOOP ----------------------------------

while ($true) {

    Show-MainMenu

    $Choice = Read-Host 'Select application (Example: 1,3,5 or A)'

    Clear-Host

    if ([string]::IsNullOrWhiteSpace($Choice)) {
        continue
    }

    $Choice = $Choice.Trim()

    if ($Choice -eq '0') {
        Clear-Host
        Write-Host ''
        Write-Host 'VINHTRAN SETUP - EXIT' -ForegroundColor Cyan
        Write-Host ''
        break
    }

    if ($Choice -match '^(?i)A$') {
        $Selected = $AppList
    }
    else {

        $Numbers = $Choice -split '[,;\s]+' |
            Where-Object { $_ -ne '' }

        $Selected = @()
        $Valid = $true

        foreach ($Number in $Numbers) {

            if ($Number -notmatch '^\d+$') {
                $Valid = $false
                break
            }

            $FoundApp = $AppList |
                Where-Object { $_.Number -eq [int]$Number } |
                Select-Object -First 1

            if (!$FoundApp) {
                $Valid = $false
                break
            }

            if ($Selected.Number -notcontains $FoundApp.Number) {
                $Selected += $FoundApp
            }
        }

        if (!$Valid -or $Selected.Count -eq 0) {
            Write-Host 'Invalid selection. Please try again.' -ForegroundColor Red
            Start-Sleep -Seconds 2
            continue
        }
    }

    Run-SelectedApps -Selection $Selected
}

# ============================================================
#                  END VINHTRAN SETUP
# ============================================================
