param(
    [Parameter(Mandatory = $true)][string]$ProjectRoot,
    [Parameter(Mandatory = $true)][string]$ApkPath,
    [Parameter(Mandatory = $true)][string]$Version,
    [Parameter(Mandatory = $true)][int]$BuildNumber,
    [string]$Notes = "",
    [string]$PreviousVersion = "",
    [string]$Aapt2 = ""
)

$ErrorActionPreference = "Stop"

$ProjectRoot = (Resolve-Path $ProjectRoot).Path
$sourceApk = (Resolve-Path $ApkPath).Path
if (-not (Test-Path $sourceApk)) {
    throw "APK not found: $sourceApk"
}

if ([string]::IsNullOrWhiteSpace($Aapt2)) {
    $candidates = @(
        "D:/Android/Sdk/build-tools/36.0.0/aapt2.exe",
        "D:/Android/Sdk/build-tools/35.0.0/aapt2.exe"
    )
    $Aapt2 = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $Aapt2) {
        $found = Get-ChildItem "D:/Android/Sdk/build-tools" -Filter "aapt2.exe" -Recurse -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1
        if ($found) { $Aapt2 = $found.FullName }
    }
}
if (-not $Aapt2 -or -not (Test-Path $Aapt2)) {
    throw "aapt2 was not found; pass -Aapt2 explicitly."
}

$badging = & $Aapt2 dump badging $sourceApk
if ($LASTEXITCODE -ne 0) { throw "aapt2 failed to read $sourceApk" }
$packageLine = $badging | Where-Object { $_ -like "package:*" } | Select-Object -First 1
if (-not $packageLine) { throw "Could not read package metadata from $sourceApk" }

$packageMatch = [regex]::Match($packageLine, "name='([^']+)' versionCode='([^']+)' versionName='([^']+)'")
if (-not $packageMatch.Success) { throw "Unexpected package metadata: $packageLine" }

$packageId = $packageMatch.Groups[1].Value
$apkVersionCode = [int]$packageMatch.Groups[2].Value
$apkVersionName = $packageMatch.Groups[3].Value

if ($apkVersionName -ne $Version -or $apkVersionCode -ne $BuildNumber) {
    throw "APK mismatch: built $apkVersionName+$apkVersionCode but requested $Version+$BuildNumber"
}

$releaseDir = Join-Path $ProjectRoot "release"
New-Item -ItemType Directory -Force -Path $releaseDir | Out-Null
$assetName = "TeleProxy-$Version+$BuildNumber.apk"
$destination = Join-Path $releaseDir $assetName
if ([System.IO.Path]::GetFullPath($sourceApk) -ne [System.IO.Path]::GetFullPath($destination)) {
    Copy-Item -Path $sourceApk -Destination $destination -Force
}

$sha256 = (Get-FileHash -Algorithm SHA256 -Path $destination).Hash.ToLowerInvariant()
$apkBytes = (Get-Item $destination).Length
$tag = "$Version+$BuildNumber"
$encodedTag = $tag.Replace("+", "%2B")
$encodedAsset = $assetName.Replace("+", "%2B")
$apkUrl = "https://github.com/moshraheem-sudo/Mtproxy/releases/download/$encodedTag/$encodedAsset"

$versionJson = [ordered]@{
    version     = $Version
    buildNumber = "$BuildNumber"
    apkUrl      = $apkUrl
    apkSize     = $apkBytes
    sha256      = $sha256
    notes       = $Notes
}
$versionPath = Join-Path $ProjectRoot "version.json"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText(
    $versionPath,
    ($versionJson | ConvertTo-Json -Depth 5),
    $utf8NoBom
)

$manifest = [ordered]@{
    version         = $Version
    buildNumber     = $BuildNumber
    packageId       = $packageId
    apk             = "release/$assetName"
    apkBytes        = $apkBytes
    apkSha256       = $sha256.ToUpperInvariant()
    tag             = $tag
    releaseAsset    = $assetName
    previousVersion = $PreviousVersion
    status          = "ready to publish"
    changes         = @($Notes -split "`r?`n" | Where-Object { $_ -ne "" })
}
$manifestPath = Join-Path $releaseDir "release-manifest.json"
[System.IO.File]::WriteAllText(
    $manifestPath,
    ($manifest | ConvertTo-Json -Depth 5),
    $utf8NoBom
)

Write-Output ("verified {0}+{1} ({2} bytes, sha256 {3})" -f $Version, $BuildNumber, $apkBytes, $sha256)
Write-Output $destination
