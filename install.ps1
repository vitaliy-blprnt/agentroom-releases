$ErrorActionPreference = "Stop"

$Repo = if ($env:AGENTROOM_RELEASES_REPO) { $env:AGENTROOM_RELEASES_REPO } else { "vitaliy-blprnt/agentroom-releases" }
$Version = if ($env:AGENTROOM_VERSION) { $env:AGENTROOM_VERSION } else { "latest" }
$InstallDir = if ($env:AGENTROOM_INSTALL_DIR) { $env:AGENTROOM_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "Programs\AgentRoom Host" }

$Arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()
if ($Arch -ne "x64") {
    throw "Unsupported Windows architecture '$Arch'. Currently x64 (x86_64-pc-windows-msvc) is published."
}

$Target = "x86_64-pc-windows-msvc"
$Asset = "agentroom-host-$Target.zip"

if ($Version -eq "latest") {
    $BaseUrl = "https://github.com/$Repo/releases/latest/download"
} else {
    $BaseUrl = "https://github.com/$Repo/releases/download/$Version"
}

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("agentroom-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null

try {
    $ArchivePath = Join-Path $TmpDir $Asset
    $ChecksumPath = Join-Path $TmpDir "$Asset.sha256"

    Write-Host "Downloading $Asset from $Repo ($Version)..."
    Invoke-WebRequest -Uri "$BaseUrl/$Asset" -OutFile $ArchivePath -UseBasicParsing
    Invoke-WebRequest -Uri "$BaseUrl/$Asset.sha256" -OutFile $ChecksumPath -UseBasicParsing

    $Expected = (Get-Content -Raw $ChecksumPath).Trim().Split()[0].ToLowerInvariant()
    $Actual = (Get-FileHash -Path $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    if (-not $Expected -or $Expected -ne $Actual) {
        throw "SHA-256 mismatch for $Asset (expected $Expected, got $Actual)"
    }
    Write-Host "SHA-256 verified."

    $ExtractDir = Join-Path $TmpDir "extract"
    Expand-Archive -Path $ArchivePath -DestinationPath $ExtractDir -Force

    $BinFile = Get-ChildItem -Path $ExtractDir -Recurse -Filter "agentroom-host.exe" | Select-Object -First 1
    if (-not $BinFile) {
        throw "agentroom-host.exe not found inside $Asset"
    }

    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    $DestPath = Join-Path $InstallDir "agentroom-host.exe"
    Copy-Item -Path $BinFile.FullName -Destination $DestPath -Force

    # Create Start Menu shortcut for headless system-tray launch (no console window)
    try {
        $ProgramsDir = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"
        if (Test-Path $ProgramsDir) {
            $Shell = New-Object -ComObject WScript.Shell
            $Shortcut = $Shell.CreateShortcut((Join-Path $ProgramsDir "AgentRoom Host.lnk"))
            $Shortcut.TargetPath = $DestPath
            $Shortcut.WorkingDirectory = $InstallDir
            $Shortcut.Description = "AgentRoom Host headless system-tray app"
            $Shortcut.Save()
        }
    } catch {
        Write-Warning "Could not create Start Menu shortcut: $_"
    }

    Write-Host "Installed AgentRoom Host to $DestPath"
    Write-Host ""
    Write-Host "Launch 'AgentRoom Host' from your Start Menu (or double-click $DestPath)."
    Write-Host "Then click the AgentRoom icon in your system tray and choose 'Link to AgentRoom...'."
} finally {
    if (Test-Path $TmpDir) {
        Remove-Item -Path $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
