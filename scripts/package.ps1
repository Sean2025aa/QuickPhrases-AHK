#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$RuntimeZip
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$runtime = (Resolve-Path -LiteralPath $RuntimeZip).Path
$expected = 'a7e5459aff855adb13a82243921c3d19ac773f2b531ce0bcb0eeacd82e20ee41'
if ((Get-FileHash -LiteralPath $runtime -Algorithm SHA256).Hash -ne $expected) {
    throw '请使用 AutoHotkey 官方发布的 AutoHotkey_2.0.34.zip，当前文件哈希不匹配。'
}

# 只打包发布所需文件。严禁递归复制运行目录，以免带入个人词库。
$files = @(
    '常用语助手.ahk', '使用说明.md', 'LICENSE',
    'lib/Book.ahk', 'lib/Dialogs.ahk', 'lib/Panel.ahk', 'lib/Windows.ahk',
    'lib/phrase.ico'
)
$dist = Join-Path $root 'dist'
$null = New-Item -ItemType Directory -Path $dist -Force
$output = Join-Path $dist 'QuickPhrases-AHK-win-x64.zip'
$stage = Join-Path $dist ([IO.Path]::GetRandomFileName())
$prefix = '常用语助手/'
$source = [IO.Compression.ZipFile]::OpenRead($runtime)
try {
    $package = [IO.Compression.ZipFile]::Open($stage, 'Create', [Text.Encoding]::UTF8)
    try {
        foreach ($file in $files) {
            $path = Join-Path $root $file
            $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($package, $path, $prefix + $file)
        }
        $entries = [ordered]@{
            'AutoHotkey64.exe' = '常用语助手.exe'
            'license.txt' = 'lib/AutoHotkey-LICENSE.txt'
        }
        foreach ($key in $entries.Keys) {
            $entry = $source.GetEntry($key)
            $target = $package.CreateEntry($prefix + $entries[$key])
            $target.LastWriteTime = $entry.LastWriteTime
            $reader = $entry.Open()
            try {
                $writer = $target.Open()
                try { $reader.CopyTo($writer) } finally { $writer.Dispose() }
            } finally { $reader.Dispose() }
        }
    } finally { $package.Dispose() }
    [IO.File]::Move($stage, $output, $true)
} finally {
    $source.Dispose()
    if (Test-Path -LiteralPath $stage) {
        Remove-Item -LiteralPath $stage
    }
}
Get-FileHash -LiteralPath $output -Algorithm SHA256
