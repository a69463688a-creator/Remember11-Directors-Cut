$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = Split-Path $PSScriptRoot -Parent
$version = (Get-Content -Raw -LiteralPath "$root\package.json" -Encoding UTF8 | ConvertFrom-Json).version
$archive = Join-Path $root "dist\Remember11-Directors-Cut-v$version-win-x64.zip"
$test = Join-Path $root ('.test-artifacts\' + [Guid]::NewGuid().ToString('N'))
$first = Join-Path $test 'first copy\Remember11'
$other = Join-Path $test 'second copy\Remember11'
$allowed = @(
    'Remember11/Readme.txt', 'Remember11/Remember11.exe', 'Remember11/Remember11.exe.config',
    'Remember11/lib/Microsoft.Web.WebView2.Core.dll', 'Remember11/lib/Microsoft.Web.WebView2.WinForms.dll',
    'Remember11/lib/WebView2Loader.dll', 'Remember11/licenses/WebView2-LICENSE.txt',
    'Remember11/licenses/WebView2-NOTICE.txt', 'Remember11/web/Remember11.html'
)
$reader = [IO.Compression.ZipFile]::OpenRead($archive)
try {
    $files = $reader.Entries | ForEach-Object { $_.FullName.Replace('\','/') }
    if (Compare-Object $files $allowed) { throw 'Archive differs from release allowlist' }
} finally { $reader.Dispose() }
foreach ($folder in @($first,$other)) {
    [IO.Compression.ZipFile]::ExtractToDirectory($archive,(Split-Path $folder -Parent))
    $csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
    & $csc /nologo /target:winexe /platform:x64 /codepage:65001 "/out:$folder\Smoke.exe" /r:System.Windows.Forms.dll /r:System.Drawing.dll "/r:$folder\lib\Microsoft.Web.WebView2.Core.dll" "/r:$folder\lib\Microsoft.Web.WebView2.WinForms.dll" "$PSScriptRoot\WindowsSmoke.cs"
    if ($LASTEXITCODE -ne 0) { throw 'Smoke test compilation failed' }
    Copy-Item -LiteralPath "$folder\Remember11.exe.config" -Destination "$folder\Smoke.exe.config"
}
function Test-GuideCopy([string]$Folder, [string]$Mode) {
    $process = Start-Process -FilePath "$Folder\Smoke.exe" -ArgumentList $Mode -WorkingDirectory $Folder -WindowStyle Hidden -PassThru
    if (!$process.WaitForExit(32000)) {
        $process.Kill()
        throw "Timed out testing $Mode"
    }
    $result = Get-Content -Raw -LiteralPath "$Folder\smoke-result.txt"
    if ($process.ExitCode -ne 0 -or $result -ne ('"' + $Mode + '"')) { throw "Test $Mode returned $result" }
    Write-Output "$Mode passed"
}
Test-GuideCopy $first 'write'
Test-GuideCopy $first 'resume'
Test-GuideCopy $other 'clean'
if ((Get-Content "$first\lib\copy.id") -eq (Get-Content "$other\lib\copy.id")) { throw 'Shared profile' }
Write-Output 'Verified fresh packaged app, persistence and isolated second copy.'
