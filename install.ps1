$ErrorActionPreference = "Stop"

function Install-AgentRoomBinary($SourcePath, $InstallPath) {
    $InstallPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($InstallPath)
    [void][IO.Directory]::CreateDirectory($InstallPath)
    $DestPath = Join-Path $InstallPath 'agentroom-host.exe'
    if (Test-Path -LiteralPath $DestPath -PathType Container) {
        throw "Executable destination is a directory: $DestPath"
    }
    $Existing = Get-Item -LiteralPath $DestPath -Force -ErrorAction SilentlyContinue
    if ($Existing -and ($Existing.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Executable destination is a reparse point: $DestPath"
    }

    if (-not ('AgentRoomInstaller.Native' -as [type])) {
        Add-Type -TypeDefinition @'
using System.ComponentModel;
using System.Runtime.InteropServices;
namespace AgentRoomInstaller {
    public static class Native {
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
        private static extern bool MoveFileExW(string source, string destination, int flags);
        public static void Replace(string source, string destination) {
            const int ReplaceExisting = 1; // Never permit a cross-volume copy.
            if (!MoveFileExW(source, destination, ReplaceExisting))
                throw new Win32Exception(Marshal.GetLastWin32Error());
        }
    }
}
'@
    }

    $StagePath = Join-Path $InstallPath ('.agentroom-host.' + [guid]::NewGuid().ToString('N') + '.tmp')
    $Stage = [IO.File]::Open($StagePath, 'CreateNew', 'Write', 'None')
    try {
        $Stage.Dispose()
        $Acl = [Security.AccessControl.FileSecurity]::new()
        $Acl.SetAccessRuleProtection($true, $false)
        $User = [Security.Principal.WindowsIdentity]::GetCurrent()
        try { $UserSid = $User.User.Value } finally { $User.Dispose() }
        $ExpectedSids = @($UserSid, 'S-1-5-18', 'S-1-5-32-544') | Sort-Object -Unique
        foreach ($Sid in $ExpectedSids) {
            $Acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
                [Security.Principal.SecurityIdentifier]::new($Sid), 'FullControl', 'Allow'))
        }
        Set-Acl -LiteralPath $StagePath -AclObject $Acl
        $VerifiedAcl = Get-Acl -LiteralPath $StagePath
        $Rules = @($VerifiedAcl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]))
        $ActualSids = @($Rules | ForEach-Object { $_.IdentityReference.Value } | Sort-Object)
        if (-not $VerifiedAcl.AreAccessRulesProtected -or ($ActualSids -join ',') -cne ($ExpectedSids -join ',') -or
                ($Rules | Where-Object { $_.IsInherited -or $_.AccessControlType -ne 'Allow' -or $_.FileSystemRights -ne 'FullControl' })) {
            throw "Staged executable ACL verification failed: $StagePath"
        }
        $Source = [IO.File]::OpenRead($SourcePath)
        try {
            $Stage = [IO.File]::Open($StagePath, 'Open', 'Write', 'None')
            try {
                $Source.CopyTo($Stage)
                $Stage.Flush($true)
            } finally { $Stage.Dispose() }
        } finally { $Source.Dispose() }

        [AgentRoomInstaller.Native]::Replace($StagePath, $DestPath)
        $StagePath = $null
        return $DestPath
    } finally {
        if ($StagePath) { [IO.File]::Delete($StagePath) }
    }
}

$Repo = "vitaliy-blprnt/agentroom-releases"
$Version = $env:AGENTROOM_VERSION
$Cert = $env:AGENTROOM_RELEASE_CERT
if ($Version -cnotmatch '\A(?:host-)?v[0-9]+\.[0-9]+\.[0-9]+\z') {
    throw "Set AGENTROOM_VERSION to an exact release tag (e.g. v0.1.0)."
}
if (-not $Cert -or -not (Test-Path -LiteralPath $Cert -PathType Leaf)) {
    throw "Set AGENTROOM_RELEASE_CERT to the release signer DER certificate from a trusted source."
}
$InstallDir = if ($env:AGENTROOM_INSTALL_DIR) { $env:AGENTROOM_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "Programs\AgentRoom" }

$Arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()
if ($Arch -ne "x64") {
    throw "Unsupported Windows architecture '$Arch'. Currently x64 (x86_64-pc-windows-msvc) is published."
}

$Target = "x86_64-pc-windows-msvc"
$Asset = "agentroom-host-$Target.zip"

$BaseUrl = "https://github.com/$Repo/releases/download/$Version"

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("agentroom-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null

try {
    $ArchivePath = Join-Path $TmpDir $Asset
    $ManifestPath = Join-Path $TmpDir "RELEASE-MANIFEST.txt"
    $SignaturePath = Join-Path $TmpDir "RELEASE-MANIFEST.sig"

    Write-Host "Downloading $Asset from $Repo ($Version)..."
    Invoke-WebRequest -Uri "$BaseUrl/$Asset" -OutFile $ArchivePath -UseBasicParsing
    Invoke-WebRequest -Uri "$BaseUrl/RELEASE-MANIFEST.txt" -OutFile $ManifestPath -UseBasicParsing
    Invoke-WebRequest -Uri "$BaseUrl/RELEASE-MANIFEST.sig" -OutFile $SignaturePath -UseBasicParsing

    $Certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new((Resolve-Path -LiteralPath $Cert).Path)
    try {
        $Key = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey($Certificate)
        if (-not $Key) { throw "Expected an RSA release certificate." }
        try {
            if (-not $Key.VerifyData([IO.File]::ReadAllBytes($ManifestPath), [IO.File]::ReadAllBytes($SignaturePath),
                    [System.Security.Cryptography.HashAlgorithmName]::SHA256, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)) {
                throw "Release manifest signature did not verify."
            }
        } finally { $Key.Dispose() }
    } finally { $Certificate.Dispose() }

    $Lines = Get-Content -LiteralPath $ManifestPath
    if ($Lines[0] -cnotmatch ('\Aagentroom-host-release-v1 ' + [regex]::Escape($Version) + ' [a-f0-9]{40}\z')) {
        throw "Release manifest tag did not match $Version."
    }
    $Entry = '^([a-f0-9]{64})  ' + [regex]::Escape($Asset) + '$'
    $Hashes = @($Lines | Where-Object { $_ -cmatch $Entry })
    if ($Hashes.Count -ne 1 -or $Hashes[0].Substring(0, 64) -cne (Get-FileHash -LiteralPath $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()) {
        throw "SHA-256 mismatch or invalid manifest entry for $Asset."
    }
    Write-Host "Signature and SHA-256 verified."

    $ExtractDir = Join-Path $TmpDir "extract"
    Expand-Archive -LiteralPath $ArchivePath -DestinationPath $ExtractDir -Force

    $BinFile = Get-ChildItem -LiteralPath $ExtractDir -Recurse -File -Filter "agentroom-host.exe" | Select-Object -First 1
    if (-not $BinFile) {
        throw "agentroom-host.exe not found inside $Asset"
    }

    $DestPath = Install-AgentRoomBinary $BinFile.FullName $InstallDir
    $InstallDir = Split-Path -LiteralPath $DestPath

    try {
        $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
        if (($UserPath -split ';') -notcontains $InstallDir) {
            $NewPath = if ($UserPath) { "$UserPath;$InstallDir" } else { $InstallDir }
            [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
        }
        if (($env:Path -split ';') -notcontains $InstallDir) {
            $env:Path = "$InstallDir;$env:Path"
        }
    } catch {
        Write-Warning "Could not update PATH; add '$InstallDir' manually: $_" -WarningAction Continue
    }

    Write-Host "Installed agentroom-host CLI to $DestPath"
    Write-Host ""
    Write-Host "Windows supports login, key management, and diagnostics only. The daemon does not run on Windows."
    Write-Host "Next steps:"
    Write-Host "  agentroom-host login --org <your-org>"
    Write-Host "  agentroom-host doctor"
} finally {
    if (Test-Path -LiteralPath $TmpDir) {
        Remove-Item -LiteralPath $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
