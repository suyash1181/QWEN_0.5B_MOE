param(
    [ValidateSet('menu','1bit','2bit','4bit','8bit','16bit','32bit')]
    [string]$Precision = 'menu'
)
$ErrorActionPreference = 'Stop'
if ($Precision -eq 'menu') {
    Write-Host 'Qwen 0.5B'
    Write-Host '1  1-bit mixed'
    Write-Host '2  2-bit'
    Write-Host '3  4-bit (recommended)'
    Write-Host '4  8-bit'
    Write-Host '5  16-bit'
    Write-Host '6  32-bit'
    $choice = Read-Host 'Choose a version (1-6)'
    $choices = @{'1'='1bit'; '2'='2bit'; '3'='4bit'; '4'='8bit'; '5'='16bit'; '6'='32bit'}
    if (!$choices.ContainsKey($choice)) { exit 1 }
    $Precision = $choices[$choice]
}
$models = @{
    '1bit' = @('Qwen2.5-0.5B-Instruct-mixed-Q1.gguf', 8101)
    '2bit' = @('Qwen2.5-0.5B-Instruct-Q2_K.gguf', 8103)
    '4bit' = @('Qwen2.5-0.5B-Instruct-Q4_K_M.gguf', 8104)
    '8bit' = @('Qwen2.5-0.5B-Instruct-Q8_0.gguf', 8105)
    '16bit' = @('Qwen2.5-0.5B-Instruct-F16.gguf', 8106)
    '32bit' = @('Qwen2.5-0.5B-Instruct-F32.gguf', 8107)
}
$model = Join-Path $PSScriptRoot $models[$Precision][0]
$port = $models[$Precision][1]
$runtime = Join-Path $PSScriptRoot 'runtime\llama-server.exe'
if ($Precision -eq '32bit' -and !(Test-Path -LiteralPath $model)) {
    $cache = Join-Path $env:LOCALAPPDATA 'QwenPrecision'
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $model = Join-Path $cache 'Qwen2.5-0.5B-Instruct-F32.gguf'
    if (!(Test-Path -LiteralPath $model) -or (Get-Item -LiteralPath $model).Length -ne 1982084896) {
        $source = Join-Path $PSScriptRoot 'Qwen2.5-0.5B-Instruct-F16.gguf'
        $quantizer = Join-Path $PSScriptRoot 'runtime\llama-quantize.exe'
        if (!(Test-Path -LiteralPath $source) -or !(Test-Path -LiteralPath $quantizer)) { throw '32-bit conversion files are missing.' }
        $temporary = Join-Path $cache 'Qwen-F32-building.gguf'
        Write-Host 'Creating the 32-bit model on this PC. This needs about 2 GB of free disk space.'
        & $quantizer $source $temporary F32 8
        if ($LASTEXITCODE -ne 0 -or (Get-Item -LiteralPath $temporary).Length -ne 1982084896) { throw '32-bit conversion failed.' }
        Move-Item -LiteralPath $temporary -Destination $model -Force
    }
}
if (!(Test-Path -LiteralPath $model)) { throw "Model missing: $model" }
$url = "http://127.0.0.1:$port"
$existing = $null
try { $existing = Invoke-RestMethod "$url/props" -TimeoutSec 2 } catch {}
if ($existing) {
    if ([IO.Path]::GetFileName($existing.model_path) -ne [IO.Path]::GetFileName($model)) { throw "Port $port is in use." }
    Start-Process $url
    exit 0
}
$arguments = "-m `"$model`" --host 127.0.0.1 --port $port --offline -ngl 0 -np 1 -c 32768 -n -1 --context-shift --temp 0.55 --repeat-penalty 1.08"
$server = Start-Process -FilePath $runtime -ArgumentList $arguments -WindowStyle Minimized -PassThru
Write-Host 'Loading. Keep the Qwen server window open while chatting.'
for ($i = 0; $i -lt 300; $i++) {
    if ($server.HasExited) { throw 'The model server exited. Check its window for details.' }
    try {
        if ((Invoke-RestMethod "$url/health" -TimeoutSec 2).status -eq 'ok') {
            Start-Process $url
            exit 0
        }
    } catch {}
    Start-Sleep -Seconds 1
}
throw 'Loading timed out. Check the server window.'
