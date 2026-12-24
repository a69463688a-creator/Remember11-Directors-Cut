$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Get-GuideChecksum([string]$FilePath) {
    $algorithm = [Security.Cryptography.SHA256]::Create()
    $stream = [IO.File]::OpenRead($FilePath)
    try {
        return [BitConverter]::ToString($algorithm.ComputeHash($stream)).Replace('-','')
    } finally { $stream.Dispose(); $algorithm.Dispose() }
}
$root = Split-Path $PSScriptRoot -Parent
$cache = Join-Path $root '.cache'
$dist = Join-Path $root 'dist'
$null = New-Item -ItemType Directory -Force -Path $cache, $dist
$version = (Get-Content -Raw -LiteralPath "$root\package.json" -Encoding UTF8 | ConvertFrom-Json).version
$sdk = '1.0.4402.50'
$pkg = "$cache\Microsoft.Web.WebView2.$sdk.nupkg"
if (!(Test-Path -LiteralPath $pkg)) {
    Invoke-WebRequest -Uri "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$sdk/microsoft.web.webview2.$sdk.nupkg" -OutFile $pkg -UseBasicParsing
}
if ((Get-GuideChecksum $pkg) -ne 'CE932A5FC2E49A050839434EEC3D31F8FF0B7CB8E2FFCC79CB541B256F4B1F2B') {
    throw 'Unexpected WebView2 SDK checksum.'
}
# Build in a new directory each time. A previously opened app must never be a packaging input.
$work = Join-Path $cache ([Guid]::NewGuid().ToString('N'))
$out = Join-Path $work 'Remember11'
$lib = Join-Path $out 'lib'
$null = New-Item -ItemType Directory -Force -Path $lib,"$out\web","$out\licenses"
Copy-Item -LiteralPath "$dist\Remember11.html" -Destination "$out\web"
Copy-Item -LiteralPath "$PSScriptRoot\Remember11.exe.config" -Destination $out
$readme = [IO.File]::ReadAllText("$PSScriptRoot\Readme.txt")
[IO.File]::WriteAllText("$out\Readme.txt", ($readme -replace '\r?\n',"`r`n"),[Text.UTF8Encoding]::new($true))
$parts = @{
    'lib/net462/Microsoft.Web.WebView2.WinForms.dll' = "$lib\Microsoft.Web.WebView2.WinForms.dll"
    'lib/net462/Microsoft.Web.WebView2.Core.dll' = "$lib\Microsoft.Web.WebView2.Core.dll"
    'runtimes/win-x64/native/WebView2Loader.dll' = "$lib\WebView2Loader.dll"
    'LICENSE.txt' = "$out\licenses\WebView2-LICENSE.txt"
    'NOTICE.txt' = "$out\licenses\WebView2-NOTICE.txt"
}
$archive = [IO.Compression.ZipFile]::OpenRead($pkg)
try {
    foreach ($name in $parts.Keys) {
        [IO.Compression.ZipFileExtensions]::ExtractToFile($archive.GetEntry($name), $parts[$name])
    }
} finally { $archive.Dispose() }

& "$PSScriptRoot\icon.ps1" -Path "$work\Remember11.ico"
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe /platform:x64 /codepage:65001 /optimize+ /debug- /utf8output `
    "/out:$out\Remember11.exe" "/win32icon:$work\Remember11.ico" "/win32manifest:$PSScriptRoot\app.manifest" `
    /r:System.Windows.Forms.dll /r:System.Drawing.dll "/r:$lib\Microsoft.Web.WebView2.Core.dll" `
    "/r:$lib\Microsoft.Web.WebView2.WinForms.dll" "$PSScriptRoot\Program.cs"
if ($LASTEXITCODE -ne 0) { throw 'C# compilation failed.' }

$zipName = "Remember11-Directors-Cut-v$version-win-x64.zip"
$zip = Join-Path $work $zipName
$payload = @('Remember11.exe','Remember11.exe.config','Readme.txt','web/Remember11.html')
$payload += $parts.Values | ForEach-Object { $_.Substring($out.Length + 1).Replace('\','/') }
$release = [IO.Compression.ZipFile]::Open($zip, [IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($relative in $payload) {
        $file = Join-Path $out $relative
        $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($release, $file, "Remember11/$relative", [IO.Compression.CompressionLevel]::Optimal)
    }
} finally { $release.Dispose() }
Copy-Item -LiteralPath $zip -Destination $dist -Force
Write-Output "$dist\$zipName"
Write-Output (Get-GuideChecksum "$dist\$zipName")
