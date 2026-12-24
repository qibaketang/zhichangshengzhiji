param([Parameter(Mandatory=$true)][string]$Godot)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Get-Content -LiteralPath (Join-Path $root 'project.godot') -Encoding UTF8 -Raw
$name = [regex]::Match($project, '(?m)^config/name="([^"]+)"').Groups[1].Value
$version = [regex]::Match($project, '(?m)^config/version="([0-9.]+)"').Groups[1].Value
if (-not $name -or -not $version) { throw 'Missing project title or version' }
$release = Join-Path $root 'release'
$folder = Join-Path $release "v$version"
$exe = Join-Path $folder "$name.exe"
$archive = Join-Path $release "$name-v$version-Windows.zip"
New-Item -ItemType Directory -Path $folder -Force | Out-Null
& $Godot --headless --path $root --import
if ($LASTEXITCODE) { throw 'Resource import failed' }
foreach ($test in 'check','gdd_examples','routes','life','streets','actor_space','office','yunfan','retail','jobs','street_week','neighborhood','venue_week','fishing') {
    $testLog = Join-Path $root "dev/verify-$test.log"
    & $Godot --headless --path $root --log-file $testLog --script "res://tests/$test.gd"
    # A script failure can abort one scenario without making SceneTree.quit() fail.
    if ($LASTEXITCODE -or (Select-String -LiteralPath $testLog -Pattern '^(SCRIPT )?ERROR:' -Quiet)) {
        throw "Test failed: $test (see $testLog)"
    }
}
& $Godot --headless --path $root --export-release 'Windows Desktop' $exe
if ($LASTEXITCODE -or -not (Test-Path -LiteralPath $exe)) { throw 'Export failed' }
$files = @($exe)
foreach ($item in (Get-ChildItem -LiteralPath (Join-Path $root 'docs') -Filter '*.txt' -File)) {
    $files += (Copy-Item -LiteralPath $item.FullName -Destination $folder -Force -PassThru).FullName
}
# Compress-Archive opens the new executable exclusively on Windows PowerShell.
# Stream only the intended files, allowing simultaneous read-only access.
Add-Type -AssemblyName System.IO.Compression
$target = [System.IO.File]::Create($archive)
try {
    $zip = [System.IO.Compression.ZipArchive]::new($target, [System.IO.Compression.ZipArchiveMode]::Create, $true, [Text.Encoding]::UTF8)
    try {
        foreach ($path in $files) {
            $deadline = [DateTime]::UtcNow.AddSeconds(45)
            while ($true) {
                try {
                    $source = [System.IO.File]::OpenRead($path)
                    break
                } catch [System.IO.IOException] {
                    if ([DateTime]::UtcNow -ge $deadline) { throw }
                    Start-Sleep -Milliseconds 500
                }
            }
            try {
                $entry = $zip.CreateEntry([System.IO.Path]::GetFileName($path))
                $destination = $entry.Open()
                try { $source.CopyTo($destination) }
                finally { $destination.Dispose() }
            } finally { $source.Dispose() }
        }
    } finally { $zip.Dispose() }
} finally { $target.Dispose() }
Get-FileHash -Algorithm SHA256 -LiteralPath $archive
