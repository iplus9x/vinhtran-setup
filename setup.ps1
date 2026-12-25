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

# ---------------- CONFIGURATION (A-Z ORDER) -----------------

$PaperBatRepo = 'TargetZero1/paperbat'
$PaperBatTag = 'v1.1.4'
$PaperBatPortableDir = Join-Path $env:LOCALAPPDATA 'Programs\PaperBat'

$FluentCleanerRepo = 'builtbybel/FluentCleaner'
$FluentCleanerFallbackDir = Join-Path $env:ProgramFiles 'FluentCleaner'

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
        Name            = 'FluentCleaner'
        Id              = 'Builtbybel.FluentCleaner'
        RegistryPattern = '^FluentCleaner(\s|$)'
        ExePaths        = @()
    }
    [PSCustomObject]@{
        Number          = 3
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
        Number          = 4
        Name            = 'K-Lite Codec Pack Standard'
        Id              = 'CodecGuide.K-LiteCodecPack.Standard'
        RegistryPattern = '^K-Lite Codec Pack'
        ExePaths        = @(
            "${env:ProgramFiles(x86)}\K-Lite Codec Pack\MPC-HC64\mpc-hc64.exe",
            "$env:ProgramFiles\K-Lite Codec Pack\MPC-HC64\mpc-hc64.exe"
        )
    }
    [PSCustomObject]@{
        Number          = 5
        Name            = 'PaperBat'
        Id              = 'PAPERBAT_GITHUB'
        RegistryPattern = '^PaperBat(\s|$)'
        ExePaths        = @(
            "$env:ProgramFiles\PaperBat\PaperBat.exe",
            "${env:ProgramFiles(x86)}\PaperBat\PaperBat.exe",
            "$env:LOCALAPPDATA\Programs\PaperBat\PaperBat.exe",
            "$env:LOCALAPPDATA\PaperBat\PaperBat.exe"
        )
    }
    [PSCustomObject]@{
        Number          = 6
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
        Number          = 7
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
        Number          = 8
        Name            = 'WinRAR'
        Id              = 'RARLab.WinRAR'
        RegistryPattern = '^WinRAR(\s|$)'
        ExePaths        = @(
            "$env:ProgramFiles\WinRAR\WinRAR.exe",
            "${env:ProgramFiles(x86)}\WinRAR\WinRAR.exe"
        )
    }
    [PSCustomObject]@{
        Number          = 9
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

    param([bool]$NeedWinget = $true)

    Show-Status 'Checking Windows environment...'

    $OS = Get-CimInstance Win32_OperatingSystem

    if ($OS.Caption -notmatch 'Windows 10|Windows 11') {
        throw 'This script supports Windows 10 and Windows 11 only.'
    }

    if (![Environment]::Is64BitOperatingSystem) {
        throw '64-bit Windows is required.'
    }

    if ($NeedWinget -and ([version]$OS.Version -lt [version]'10.0.17763')) {
        throw 'Windows build 17763 or later is required for WinGet.'
    }

    if (!(Test-Administrator)) {
        throw 'Please run PowerShell as Administrator.'
    }

    Write-Log "Operating System: $($OS.Caption)"
    Write-Log "Windows Version: $($OS.Version)"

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

    if ($NeedWinget) {

        Install-WinGet | Out-Null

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

# ---------------- EXECUTABLE DISCOVERY HELPERS --------------

function Resolve-ExecutableTarget {

    param([string]$Path)

    if (!$Path -or !(Test-Path -LiteralPath $Path)) {
        return $null
    }

    try {
        $Item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
        if ($Item -and $Item.Target) {
            $Target = @($Item.Target)[0]
            if ($Target -and (Test-Path -LiteralPath $Target)) {
                return $Target
            }
        }
    }
    catch {}

    return $Path
}

function Find-BestExecutableInDir {

    param(
        [string]$Directory,
        [string[]]$PreferredNames = @()
    )

    if (!$Directory -or !(Test-Path -LiteralPath $Directory)) {
        return $null
    }

    $Exes = @(Get-ChildItem -LiteralPath $Directory -Filter '*.exe' -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notmatch '(?i)(unins|setup|install|update|createdump|crashpad)' })

    if ($Exes.Count -eq 0) {
        return $null
    }

    $Best = $Exes | Sort-Object -Property @(
        @{
            Expression = {
                $FileName = $_.Name
                if ($PreferredNames -contains $FileName) { 100 }
                elseif ($FileName -match '(?i)(fluentcleaner|fcleaner)') { 80 }
                else { 10 }
            }
            Descending = $true
        },
        @{ Expression = 'Length'; Descending = $true }
    ) | Select-Object -First 1

    return $Best.FullName
}

function Find-FluentCleanerExecutable {

    $Preferred = @('FluentCleaner.exe', 'FCleaner.exe')

    # 1. Read InstallLocation / DisplayIcon directly from Uninstall Registry
    $UninstallRoots = @(
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'
    )

    foreach ($Root in $UninstallRoots) {
        if (!(Test-Path $Root)) { continue }

        $Entries = Get-ChildItem -Path $Root -ErrorAction SilentlyContinue |
            ForEach-Object { Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue } |
            Where-Object {
                ($_.DisplayName -and $_.DisplayName -match '^FluentCleaner') -or
                ($_.PSChildName -and $_.PSChildName -match 'FluentCleaner')
            }

        foreach ($Entry in $Entries) {
            if ($Entry.InstallLocation) {
                $Loc = $Entry.InstallLocation.Trim('"').Trim()
                $Found = Find-BestExecutableInDir -Directory $Loc -PreferredNames $Preferred
                if ($Found) {
                    return (Resolve-ExecutableTarget -Path $Found)
                }
            }

            if ($Entry.DisplayIcon) {
                $IconPath = ($Entry.DisplayIcon -replace ',\s*-?\d+$', '').Trim('"').Trim()
                if ($IconPath -match '\.exe$' -and (Test-Path -LiteralPath $IconPath)) {
                    return (Resolve-ExecutableTarget -Path $IconPath)
                }
            }
        }
    }

    # 2. Scan all WinGet Packages roots (User, Program Files, Program Files x86)
    $PackageRoots = @(
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'),
        (Join-Path $env:ProgramFiles 'WinGet\Packages'),
        (Join-Path ${env:ProgramFiles(x86)} 'WinGet\Packages')
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }

    foreach ($Root in $PackageRoots) {
        $PkgDirs = Get-ChildItem -LiteralPath $Root -Directory -Filter '*FluentCleaner*' -ErrorAction SilentlyContinue
        foreach ($Dir in $PkgDirs) {
            $Found = Find-BestExecutableInDir -Directory $Dir.FullName -PreferredNames $Preferred
            if ($Found) {
                return (Resolve-ExecutableTarget -Path $Found)
            }
        }
    }

    # 3. Scan standard install / fallback directories
    $StandardDirs = @(
        $FluentCleanerFallbackDir,
        "${env:ProgramFiles(x86)}\FluentCleaner",
        "$env:LOCALAPPDATA\Programs\FluentCleaner",
        "$env:LOCALAPPDATA\FluentCleaner"
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }

    foreach ($Dir in $StandardDirs) {
        $Found = Find-BestExecutableInDir -Directory $Dir -PreferredNames $Preferred
        if ($Found) {
            return (Resolve-ExecutableTarget -Path $Found)
        }
    }

    # 4. Scan WinGet Links directories and resolve symlink target
    $LinkDirs = @(
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links'),
        (Join-Path $env:ProgramFiles 'WinGet\Links'),
        (Join-Path ${env:ProgramFiles(x86)} 'WinGet\Links')
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }

    foreach ($LinkDir in $LinkDirs) {
        $LinkFile = Get-ChildItem -LiteralPath $LinkDir -Filter '*.exe' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.BaseName -match '(?i)^(fluentcleaner|fcleaner)' } |
            Select-Object -First 1

        if ($LinkFile) {
            return (Resolve-ExecutableTarget -Path $LinkFile.FullName)
        }
    }

    # 5. Fallback to PATH commands
    foreach ($CmdName in @('fluentcleaner', 'fcleaner')) {
        $Cmd = Get-Command -Name $CmdName -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($Cmd -and $Cmd.Source -and (Test-Path -LiteralPath $Cmd.Source)) {
            return (Resolve-ExecutableTarget -Path $Cmd.Source)
        }
    }

    return $null
}

function Find-UniKeyExecutable {

    $Shell = New-Object -ComObject WScript.Shell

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

    if (!$script:WingetPath) {
        return $false
    }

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

    # For FluentCleaner, require a real executable on disk so broken Registry-only installs get repaired
    if ($App.Id -eq 'Builtbybel.FluentCleaner') {
        $FcExe = Find-FluentCleanerExecutable
        if ($FcExe) {
            return [PSCustomObject]@{
                Installed = $true
                Source    = "Executable: $FcExe"
            }
        }

        return [PSCustomObject]@{
            Installed = $false
            Source    = ''
        }
    }

    # 1. Check known executable paths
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

    # 2. Check PaperBat portable directory
    if ($App.Id -eq 'PAPERBAT_GITHUB' -and (Test-Path -LiteralPath $PaperBatPortableDir)) {
        $PortableExe = Get-ChildItem -LiteralPath $PaperBatPortableDir `
            -Filter '*.exe' -File -Recurse -ErrorAction SilentlyContinue |
            Sort-Object -Property @(
                @{ Expression = { if ($_.BaseName -match '(?i)paperbat') { 1 } else { 0 } }; Descending = $true },
                @{ Expression = 'Length'; Descending = $true }
            ) | Select-Object -First 1

        if ($PortableExe) {
            return [PSCustomObject]@{
                Installed = $true
                Source    = "Portable: $($PortableExe.FullName)"
            }
        }
    }

    # 3. Check Windows Uninstall Registry keys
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

    # 4. Extra check for UniKey
    if ($App.Id -eq 'UniKey.UniKey') {
        $UniKeyExe = Find-UniKeyExecutable
        if ($UniKeyExe) {
            return [PSCustomObject]@{
                Installed = $true
                Source    = "UniKey: $UniKeyExe"
            }
        }
    }

    # 5. Fallback: WinGet package list
    if ($App.Id -notin @('FONT_CUSTOM', 'PAPERBAT_GITHUB')) {
        if (Test-WingetInstalled -PackageId $App.Id) {
            return [PSCustomObject]@{
                Installed = $true
                Source    = "WinGet: $($App.Id)"
            }
        }
    }

    return [PSCustomObject]@{
        Installed = $false
        Source    = ''
    }
}

# ---------------- FLUENTCLEANER INSTALL / REPAIR ------------

function Install-FluentCleanerFromGitHubFallback {

    Show-Status 'Downloading FluentCleaner Modern ZIP from official GitHub Releases...'

    $FcWorkDir = Join-Path $WorkFolder ('FluentCleaner_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))

    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $ApiUrl = "https://api.github.com/repos/$FluentCleanerRepo/releases/latest"
        $Headers = @{ 'User-Agent' = 'VINHTRAN-SETUP-PowerShell' }

        $Release = Invoke-RestMethod -Uri $ApiUrl -Headers $Headers -TimeoutSec 30
        $Asset = @($Release.assets) |
            Where-Object { $_.name -match '(?i)^FluentCleaner-win-x64\.zip$' } |
            Select-Object -First 1

        if (!$Asset) {
            $Asset = @($Release.assets) |
                Where-Object { $_.name -match '(?i)FluentCleaner.*x64.*\.zip$' -and $_.name -notmatch '(?i)classic' } |
                Select-Object -First 1
        }

        if (!$Asset) {
            throw 'Official FluentCleaner x64 ZIP asset not found on GitHub.'
        }

        New-Item -ItemType Directory -Path $FcWorkDir -Force | Out-Null
        $ZipPath = Join-Path $FcWorkDir $Asset.name
        $ExtractTemp = Join-Path $FcWorkDir 'extracted'

        Invoke-WebRequest -Uri $Asset.browser_download_url `
            -OutFile $ZipPath `
            -Headers $Headers `
            -UseBasicParsing `
            -TimeoutSec 300

        Expand-Archive -LiteralPath $ZipPath -DestinationPath $ExtractTemp -Force

        # Unwrap single top-level folder if present
        $TopItems = @(Get-ChildItem -LiteralPath $ExtractTemp)
        $SourceDir = if ($TopItems.Count -eq 1 -and $TopItems[0].PSIsContainer) {
            $TopItems[0].FullName
        }
        else {
            $ExtractTemp
        }

        if (Test-Path -LiteralPath $FluentCleanerFallbackDir) {
            Remove-Item -LiteralPath $FluentCleanerFallbackDir -Recurse -Force -ErrorAction SilentlyContinue
        }

        New-Item -ItemType Directory -Path $FluentCleanerFallbackDir -Force | Out-Null
        Copy-Item -Path (Join-Path $SourceDir '*') -Destination $FluentCleanerFallbackDir -Recurse -Force

        $Exe = Find-BestExecutableInDir -Directory $FluentCleanerFallbackDir -PreferredNames @('FluentCleaner.exe', 'FCleaner.exe')
        if (!$Exe) {
            throw 'Extracted FluentCleaner archive contains no valid executable.'
        }

        Write-Log "FluentCleaner GitHub fallback installed: $Exe"
        return $Exe
    }
    finally {
        if (Test-Path -LiteralPath $FcWorkDir) {
            Remove-Item -LiteralPath $FcWorkDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function Ensure-WindowsAppRuntime2 {

    Show-Status 'Checking Windows App Runtime 2.x for FluentCleaner...'

    try {
        $RuntimePkg = Get-AppxPackage -Name 'Microsoft.WindowsAppRuntime.2*' -ErrorAction SilentlyContinue |
            Sort-Object Version -Descending | Select-Object -First 1

        if (!$RuntimePkg) {
            $RuntimePkg = Get-AppxPackage -AllUsers -Name 'Microsoft.WindowsAppRuntime.2*' -ErrorAction SilentlyContinue |
                Sort-Object Version -Descending | Select-Object -First 1
        }

        if ($RuntimePkg) {
            Write-Log "Windows App Runtime detected: $($RuntimePkg.Name) ($($RuntimePkg.Version))"
            return
        }

        Show-Status 'Installing Windows App Runtime 2.x...'

        $InstallRt = Invoke-Winget -Arguments @(
            'install',
            '--id', 'Microsoft.WindowsAppRuntime.2',
            '--exact',
            '--source', 'winget',
            '--silent',
            '--accept-package-agreements',
            '--accept-source-agreements',
            '--disable-interactivity'
        )

        if ($InstallRt.ExitCode -eq 0) {
            Add-Result 'Windows App Runtime 2.x' 'SUCCESS' 'Installed dependency for FluentCleaner.'
        }
        elseif ($InstallRt.ExitCode -eq -1978335189) {
            Write-Log 'Windows App Runtime 2.x already satisfied.'
        }
        else {
            Add-Result 'Windows App Runtime 2.x' 'CHECK' "Exit code: $($InstallRt.ExitCode). Install manually if FluentCleaner does not start."
        }
    }
    catch {
        Write-Log "Windows App Runtime check warning: $($_.Exception.Message)" 'WARNING'
        Add-Result 'Windows App Runtime 2.x' 'CHECK' $_.Exception.Message
    }
}

function Create-FluentCleanerShortcuts {

    Show-Status 'Creating FluentCleaner Start Menu & Desktop shortcuts...'

    try {

        $ExePath = Find-FluentCleanerExecutable

        if (!$ExePath -or !(Test-Path -LiteralPath $ExePath)) {
            throw 'FluentCleaner executable could not be located.'
        }

        # Use All Users Start Menu (CommonPrograms) for reliable Windows Search indexing
        $StartPrograms = [Environment]::GetFolderPath('CommonPrograms')
        if (!$StartPrograms -or !(Test-Path -LiteralPath $StartPrograms)) {
            $StartPrograms = [Environment]::GetFolderPath('Programs')
        }

        $Desktop = [Environment]::GetFolderPath('Desktop')

        $Targets = @()
        if ($StartPrograms -and (Test-Path -LiteralPath $StartPrograms)) {
            $Targets += [PSCustomObject]@{ Label = 'Start Menu'; Path = (Join-Path $StartPrograms 'FluentCleaner.lnk') }
        }
        if ($Desktop -and (Test-Path -LiteralPath $Desktop)) {
            $Targets += [PSCustomObject]@{ Label = 'Desktop'; Path = (Join-Path $Desktop 'FluentCleaner.lnk') }
        }

        if ($Targets.Count -eq 0) {
            throw 'Neither Start Menu nor Desktop folder was found.'
        }

        $Shell = New-Object -ComObject WScript.Shell
        $VerifiedLabels = @()

        foreach ($Item in $Targets) {
            $Shortcut = $Shell.CreateShortcut($Item.Path)
            $Shortcut.TargetPath = $ExePath
            $Shortcut.WorkingDirectory = Split-Path $ExePath
            $Shortcut.IconLocation = "$ExePath,0"
            $Shortcut.Description = 'FluentCleaner - Windows System Cleaner'
            $Shortcut.Save()

            if (Test-Path -LiteralPath $Item.Path) {
                $VerifiedLabels += $Item.Label
            }
        }

        if ($VerifiedLabels.Count -gt 0) {
            Add-Result 'FluentCleaner Shortcut' 'SUCCESS' ("Verified ({0}) -> {1}" -f ($VerifiedLabels -join ', '), $ExePath)
        }
        else {
            throw 'Shortcut files could not be verified after creation.'
        }
    }
    catch {
        Add-Result 'FluentCleaner Shortcut' 'FAILED' $_.Exception.Message
    }
}

function Install-FluentCleanerApp {

    param([PSCustomObject]$App)

    Show-Status "Checking $($App.Name)..."

    try {
        $ExistingExe = Find-FluentCleanerExecutable

        if ($ExistingExe) {
            Write-Host "  [SKIP] $($App.Name) is already installed ($ExistingExe)." -ForegroundColor Yellow
            Add-Result $App.Name 'SKIPPED' "Already installed (Executable: $ExistingExe)."
            return
        }

        Show-Status "Installing $($App.Name) via WinGet..."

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

        Start-Sleep -Seconds 2
        $DetectedExe = Find-FluentCleanerExecutable

        # If Registry/WinGet had an orphaned entry with no .exe, clean and force reinstall
        if (!$DetectedExe -and ($Install.ExitCode -eq -1978335189 -or (Test-WingetInstalled -PackageId $App.Id))) {
            Show-Status "Repairing orphaned $($App.Name) package..."

            [void](Invoke-Winget -Arguments @(
                'uninstall',
                '--id', $App.Id,
                '--exact',
                '--silent',
                '--disable-interactivity'
            ))

            Start-Sleep -Seconds 2

            $Install = Invoke-Winget -Arguments @(
                'install',
                '--id', $App.Id,
                '--exact',
                '--source', 'winget',
                '--silent',
                '--force',
                '--accept-package-agreements',
                '--accept-source-agreements',
                '--disable-interactivity'
            )

            Start-Sleep -Seconds 2
            $DetectedExe = Find-FluentCleanerExecutable
        }

        # Final fallback: extract official Modern ZIP from GitHub Releases into Program Files
        if (!$DetectedExe) {
            $DetectedExe = Install-FluentCleanerFromGitHubFallback
            Add-Result $App.Name 'SUCCESS' "Installed via official GitHub ZIP ($DetectedExe)."
            return
        }

        Add-Result $App.Name 'SUCCESS' "Installed and verified (Executable: $DetectedExe)."
    }
    catch {
        Add-Result $App.Name 'FAILED' $_.Exception.Message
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

# ---------------- PAPERBAT GITHUB SILENT INSTALLER ----------

function Install-PaperBat {

    param([PSCustomObject]$App)

    Show-Status "Checking $($App.Name)..."

    $PaperBatWorkDir = Join-Path $WorkFolder ('PaperBat_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))

    try {

        $Check = Get-InstalledAppInfo -App $App

        if ($Check.Installed) {
            Write-Host "  [SKIP] $($App.Name) is already installed ($($Check.Source))." -ForegroundColor Yellow
            Add-Result $App.Name 'SKIPPED' "Already installed ($($Check.Source))."
            return
        }

        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $ApiUrl = "https://api.github.com/repos/$PaperBatRepo/releases/tags/$PaperBatTag"
        $Headers = @{ 'User-Agent' = 'VINHTRAN-SETUP-PowerShell' }

        Show-Status "Fetching $($App.Name) $PaperBatTag from GitHub..."

        $Release = Invoke-RestMethod -Uri $ApiUrl -Headers $Headers -TimeoutSec 30
        $Assets = @($Release.assets)

        if ($Assets.Count -eq 0) {
            throw 'No downloadable assets found in GitHub release.'
        }

        $WinAssets = @($Assets | Where-Object {
            $_.name -match '\.(exe|msi|zip)$' -and
            $_.name -notmatch '(?i)(linux|macos|darwin|osx|ubuntu|debian|appimage|dmg|pkg|android|ios|arm64|aarch64|cli|\.sha256|\.sig)'
        })

        if ($WinAssets.Count -eq 0) {
            $Available = ($Assets | ForEach-Object { $_.name }) -join ', '
            throw "No compatible Windows asset found. Available: $Available"
        }

        $SelectedAsset = $WinAssets | Sort-Object -Property @{
            Expression = {
                $Score = 0
                $Name = $_.name
                if ($Name -match '(?i)\.msi$') { $Score += 100 }
                elseif ($Name -match '(?i)(setup|install)' -and $Name -match '(?i)\.exe$') { $Score += 90 }
                elseif ($Name -match '(?i)\.exe$' -and $Name -notmatch '(?i)portable') { $Score += 70 }
                elseif ($Name -match '(?i)\.zip$') { $Score += 60 }
                elseif ($Name -match '(?i)portable.*\.exe$') { $Score += 50 }

                if ($Name -match '(?i)(x64|win64|amd64|64bit|x86_64)') { $Score += 20 }
                if ($Name -match '(?i)(win|windows|en-us)') { $Score += 10 }
                if ($Name -match '(?i)(x86|32bit|win32)') { $Score -= 10 }
                $Score
            }
            Descending = $true
        } | Select-Object -First 1

        Write-Log "PaperBat selected asset: $($SelectedAsset.name) ($($SelectedAsset.size) bytes)"

        New-Item -ItemType Directory -Path $PaperBatWorkDir -Force | Out-Null
        $DownloadPath = Join-Path $PaperBatWorkDir $SelectedAsset.name

        Show-Status "Downloading $($SelectedAsset.name)..."

        Invoke-WebRequest -Uri $SelectedAsset.browser_download_url `
            -OutFile $DownloadPath `
            -Headers $Headers `
            -UseBasicParsing `
            -TimeoutSec 300

        if (!(Test-Path -LiteralPath $DownloadPath) -or (Get-Item -LiteralPath $DownloadPath).Length -eq 0) {
            throw 'Downloaded file is missing or empty.'
        }

        Show-Status "Installing $($App.Name) silently..."

        $Ext = [System.IO.Path]::GetExtension($DownloadPath).ToLowerInvariant()
        $InstallMode = ''
        $InstalledExe = $null

        if ($Ext -eq '.msi') {
            $InstallMode = 'MSI (Silent)'
            $Proc = Start-Process -FilePath 'msiexec.exe' `
                -ArgumentList "/i `"$DownloadPath`" /qn /norestart" `
                -PassThru -Wait
            if ($Proc.ExitCode -notin @(0, 3010)) {
                throw "MSI silent installer exited with code $($Proc.ExitCode)."
            }
        }
        elseif ($Ext -eq '.exe') {
            if ($SelectedAsset.name -match '(?i)portable') {
                $InstallMode = 'PORTABLE'
                New-Item -ItemType Directory -Path $PaperBatPortableDir -Force | Out-Null
                $InstalledExe = Join-Path $PaperBatPortableDir $SelectedAsset.name
                Copy-Item -LiteralPath $DownloadPath -Destination $InstalledExe -Force
            }
            else {
                $InstallMode = 'EXE (Silent)'
                $Proc = Start-Process -FilePath $DownloadPath `
                    -ArgumentList '/S' `
                    -PassThru -Wait
                if ($Proc.ExitCode -ne 0) {
                    throw "EXE silent installer exited with code $($Proc.ExitCode)."
                }
            }
        }
        elseif ($Ext -eq '.zip') {
            $ExtractTemp = Join-Path $PaperBatWorkDir 'extracted'
            Expand-Archive -LiteralPath $DownloadPath -DestinationPath $ExtractTemp -Force

            $InnerInstaller = Get-ChildItem -LiteralPath $ExtractTemp -Recurse -File |
                Where-Object { $_.Name -match '(?i)(setup|install).*\.exe$|\.msi$' } |
                Select-Object -First 1

            if ($InnerInstaller) {
                if ($InnerInstaller.Extension -ieq '.msi') {
                    $InstallMode = 'MSI (Silent)'
                    $Proc = Start-Process -FilePath 'msiexec.exe' `
                        -ArgumentList "/i `"$($InnerInstaller.FullName)`" /qn /norestart" `
                        -PassThru -Wait
                    if ($Proc.ExitCode -notin @(0, 3010)) {
                        throw "MSI silent installer exited with code $($Proc.ExitCode)."
                    }
                }
                else {
                    $InstallMode = 'EXE (Silent)'
                    $Proc = Start-Process -FilePath $InnerInstaller.FullName `
                        -ArgumentList '/S' `
                        -PassThru -Wait
                    if ($Proc.ExitCode -ne 0) {
                        throw "EXE silent installer exited with code $($Proc.ExitCode)."
                    }
                }
            }
            else {
                $InstallMode = 'PORTABLE'
                if (Test-Path -LiteralPath $PaperBatPortableDir) {
                    Remove-Item -LiteralPath $PaperBatPortableDir -Recurse -Force
                }
                New-Item -ItemType Directory -Path $PaperBatPortableDir -Force | Out-Null
                Copy-Item -Path (Join-Path $ExtractTemp '*') -Destination $PaperBatPortableDir -Recurse -Force

                $MainExe = Get-ChildItem -LiteralPath $PaperBatPortableDir -Filter '*.exe' -Recurse -File |
                    Sort-Object -Property @(
                        @{ Expression = { if ($_.BaseName -match '(?i)paperbat') { 1 } else { 0 } }; Descending = $true },
                        @{ Expression = 'Length'; Descending = $true }
                    ) | Select-Object -First 1

                if (!$MainExe) {
                    throw 'Extracted ZIP archive contains no .exe file.'
                }
                $InstalledExe = $MainExe.FullName
            }
        }

        if ($InstallMode -eq 'PORTABLE' -and $InstalledExe) {
            $Desktop = [Environment]::GetFolderPath('Desktop')
            if ($Desktop -and (Test-Path -LiteralPath $Desktop)) {
                $Shell = New-Object -ComObject WScript.Shell
                $ShortcutPath = Join-Path $Desktop 'PaperBat.lnk'
                $Shortcut = $Shell.CreateShortcut($ShortcutPath)
                $Shortcut.TargetPath = $InstalledExe
                $Shortcut.WorkingDirectory = Split-Path $InstalledExe
                $Shortcut.Description = 'PaperBat PDF Reader'
                $Shortcut.Save()
            }
            Add-Result $App.Name 'SUCCESS' "Portable installed ($InstalledExe)."
            return
        }

        Start-Sleep -Seconds 2
        $Verify = Get-InstalledAppInfo -App $App

        if ($Verify.Installed) {
            Add-Result $App.Name 'SUCCESS' "Installed ($InstallMode) and verified ($($Verify.Source))."
        }
        else {
            Add-Result $App.Name 'CHECK' "Installer ($($SelectedAsset.name)) completed. Verify manually."
        }
    }
    catch {
        Add-Result $App.Name 'FAILED' $_.Exception.Message
    }
    finally {
        if (Test-Path -LiteralPath $PaperBatWorkDir) {
            Remove-Item -LiteralPath $PaperBatWorkDir -Recurse -Force -ErrorAction SilentlyContinue
        }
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

    $NeedWinget = @(
        $Selection | Where-Object { $_.Id -notin @('FONT_CUSTOM', 'PAPERBAT_GITHUB') }
    ).Count -gt 0

    try {
        Initialize-System -NeedWinget $NeedWinget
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
        elseif ($App.Id -eq 'PAPERBAT_GITHUB') {
            Install-PaperBat -App $App
        }
        elseif ($App.Id -eq 'Builtbybel.FluentCleaner') {
            Install-FluentCleanerApp -App $App
        }
        else {
            Install-WingetApp -App $App
        }
    }

    $FluentApp = $Selection |
        Where-Object { $_.Id -eq 'Builtbybel.FluentCleaner' } |
        Select-Object -First 1

    if ($FluentApp) {

        $FluentExe = Find-FluentCleanerExecutable

        if ($FluentExe) {
            Ensure-WindowsAppRuntime2
            Create-FluentCleanerShortcuts
        }
        else {
            Add-Result 'FluentCleaner Shortcut' 'SKIPPED' 'FluentCleaner executable not verified.'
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
