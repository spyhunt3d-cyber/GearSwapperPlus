# tools/release.ps1: build GearSwapperPlus-v<version>.zip and publish a GitHub release.
#   powershell -File tools/release.ps1 -Notes "What changed"
# The version comes from addon/GearSwapperPlus/GearSwapperPlus.toc (## Version). Bump it first.
param([string]$Notes, [switch]$ZipOnly)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root
$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")

$version = (Select-String -Path addon\GearSwapperPlus\GearSwapperPlus.toc -Pattern '^## Version:\s*(\S+)').Matches[0].Groups[1].Value
$tag = "v$version"
if (-not $ZipOnly -and (git tag --list $tag)) { throw "$tag already exists: bump ## Version in the TOC." }
if (git status --porcelain) { throw "Uncommitted changes: commit them first." }

Push-Location tools
$out = lua test.lua | Select-Object -Last 1
Pop-Location
if ($out -notmatch ', 0 failed') { throw "Tests failed: $out" }

New-Item -ItemType Directory -Force dist | Out-Null
$zip = "dist\GearSwapperPlus-$tag.zip"
if (Test-Path $zip) { Remove-Item $zip }
# zip root GearSwapperPlus/, forward slashes (Compress-Archive on PowerShell 5 writes backslashes)
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$src = (Resolve-Path addon\GearSwapperPlus).Path
$archive = [IO.Compression.ZipFile]::Open((Join-Path $root $zip), "Create")
Get-ChildItem -Recurse -File $src | ForEach-Object {
    $name = "GearSwapperPlus/" + $_.FullName.Substring($src.Length + 1).Replace("\", "/")
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $_.FullName, $name)
}
$archive.Dispose()

if ($ZipOnly) { Write-Output $zip; return }
if (-not $Notes) { throw "Give -Notes." }
git tag -a $tag -m "GearSwapper+ $tag"
git push origin $tag
gh release create $tag $zip --title "GearSwapper+ $tag" --notes $Notes
