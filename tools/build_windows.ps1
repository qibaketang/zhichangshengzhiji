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
foreach ($test in 'check','gdd_examples','routes','life','streets','actor_space','office','yunfan','retail','jobs','street_week','fishing') {
    & $Godot --headless --path $root --script "res://tests/$test.gd"
    if ($LASTEXITCODE) { throw "Test failed: $test" }
}
& $Godot --headless --path $root --export-release 'Windows Desktop' $exe
if ($LASTEXITCODE -or -not (Test-Path -LiteralPath $exe)) { throw 'Export failed' }
$files = @($exe)
foreach ($item in (Get-ChildItem -LiteralPath (Join-Path $root 'docs') -Filter '*.txt' -File)) {
    $files += (Copy-Item -LiteralPath $item.FullName -Destination $folder -Force -PassThru).FullName
}
Compress-Archive -LiteralPath $files -DestinationPath $archive -Force
Get-FileHash -Algorithm SHA256 -LiteralPath $archive
