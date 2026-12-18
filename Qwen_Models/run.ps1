param(
    [ValidateSet('menu','1bit','2bit','4bit','8bit','16bit','32bit')]
    [string]$Precision = 'menu'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'Continue'

$models = @{
    '1bit' = @{
        File = 'Qwen2.5-0.5B-Instruct-IQ1_M.gguf'; Port = 8101
        Size = 317974560L; Sha256 = '4b7f1938adcdd2c3ac3995f3b5d099d8a93924cc24a332dddf01b8dbde1016bd'
        Url = 'https://huggingface.co/ThomasBaruzier/Qwen2.5-0.5B-Instruct-GGUF/resolve/fc06d32521c8a59d32ff9c1a246d2040c2fbfcd3/Qwen2.5-0.5B-Instruct-IQ1_M.gguf'
    }
    '2bit' = @{
        File = 'Qwen2.5-0.5B-Instruct-Q2_K.gguf'; Port = 8103
        Size = 338607520L; Sha256 = 'c929ba8be98f584d0872923e373bda0da8a261eae05dd362590c9792adfc76d2'
        Url = 'https://huggingface.co/bartowski/Qwen2.5-0.5B-Instruct-GGUF/resolve/41ba88dbac95fed2528c92514c131d73eb5a174b/Qwen2.5-0.5B-Instruct-Q2_K.gguf'
    }
    '4bit' = @{
        File = 'Qwen2.5-0.5B-Instruct-Q4_K_M.gguf'; Port = 8104
        Size = 397808192L; Sha256 = '6eb923e7d26e9cea28811e1a8e852009b21242fb157b26149d3b188f3a8c8653'
        Url = 'https://huggingface.co/bartowski/Qwen2.5-0.5B-Instruct-GGUF/resolve/41ba88dbac95fed2528c92514c131d73eb5a174b/Qwen2.5-0.5B-Instruct-Q4_K_M.gguf'
    }
    '8bit' = @{
        File = 'Qwen2.5-0.5B-Instruct-Q8_0.gguf'; Port = 8105
        Size = 531068480L; Sha256 = '25130a98aa782284a7dabea0c23245b2fd371ed47244e79d78b8ec23245fdf96'
        Url = 'https://huggingface.co/bartowski/Qwen2.5-0.5B-Instruct-GGUF/resolve/41ba88dbac95fed2528c92514c131d73eb5a174b/Qwen2.5-0.5B-Instruct-Q8_0.gguf'
    }
    '16bit' = @{
        File = 'Qwen2.5-0.5B-Instruct-F16.gguf'; Port = 8106
        Size = 994156864L; Sha256 = 'f1ad9d1174ce6ab47b584d522634c47e411b75bffdffd9a4e106e21e882392e5'
        Url = 'https://huggingface.co/bartowski/Qwen2.5-0.5B-Instruct-GGUF/resolve/41ba88dbac95fed2528c92514c131d73eb5a174b/Qwen2.5-0.5B-Instruct-f16.gguf'
    }
}

function Test-VerifiedFile([string]$Path, [long]$Size, [string]$Sha256) {
    if (!(Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    if ((Get-Item -LiteralPath $Path).Length -ne $Size) { return $false }
    if ($Sha256) {
        $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
        if ($actual -ne $Sha256) { return $false }
    }
    return $true
}

function Get-VerifiedDownload([string]$Path, [string]$Url, [long]$Size, [string]$Sha256, [string]$Label) {
    if (Test-VerifiedFile -Path $Path -Size $Size -Sha256 $Sha256) {
        Write-Host "$Label is already present."
        return
    }

    $partial = "$Path.download"
    Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
    Write-Host ("Downloading {0} ({1:N0} MB). This can take a while; keep this window open." -f $Label, ($Size / 1MB))
    try {
        $curl = Get-Command 'curl.exe' -ErrorAction SilentlyContinue
        if ($curl) {
            & $curl.Source --fail --location --retry 3 --retry-delay 2 --output $partial $Url
            if ($LASTEXITCODE -ne 0) { throw "curl exited with code $LASTEXITCODE" }
        } else {
            Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $partial -TimeoutSec 0
        }

        if (!(Test-VerifiedFile -Path $partial -Size $Size -Sha256 $Sha256)) {
            throw 'Downloaded file did not match the published size or SHA-256 checksum.'
        }
        Move-Item -LiteralPath $partial -Destination $Path -Force
    } catch {
        Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
        throw ("Could not download {0}. Check the internet connection and free disk space, then start again. Details: {1}" -f $Label, $_.Exception.Message)
    }
}

function Ensure-Runtime {
    $runtime = Join-Path $PSScriptRoot 'runtime'
    $server = Join-Path $runtime 'llama-server.exe'
    $quantizer = Join-Path $runtime 'llama-quantize.exe'
    if ((Test-Path -LiteralPath $server) -and (Test-Path -LiteralPath $quantizer)) { return $runtime }

    New-Item -ItemType Directory -Path $runtime -Force | Out-Null
    $archive = Join-Path $runtime 'llama-b13465-bin-win-cpu-x64.zip'
    Get-VerifiedDownload -Path $archive `
        -Url 'https://github.com/ggml-org/llama.cpp/releases/download/b13465/llama-b13465-bin-win-cpu-x64.zip' `
        -Size 27690439L -Sha256 '0561a1aa8ec8f4ae3417f272be7ff2b9071460ba9e2baefce8b48203cdd33be5' `
        -Label 'llama.cpp CPU runtime'
    Expand-Archive -LiteralPath $archive -DestinationPath $runtime -Force
    if (!(Test-Path -LiteralPath $server) -or !(Test-Path -LiteralPath $quantizer)) {
        throw 'The llama.cpp runtime archive did not contain the server and quantizer executables.'
    }
    return $runtime
}

if ($Precision -eq 'menu') {
    Write-Host 'Qwen2.5-0.5B-Instruct'
    Write-Host '1  1-bit IQ1_M (experimental)'
    Write-Host '2  2-bit Q2_K'
    Write-Host '3  4-bit Q4_K_M (recommended)'
    Write-Host '4  8-bit Q8_0'
    Write-Host '5  16-bit FP16'
    Write-Host '6  32-bit FP32 (converted from FP16)'
    $choice = Read-Host 'Choose a version (1-6)'
    $choices = @{'1'='1bit'; '2'='2bit'; '3'='4bit'; '4'='8bit'; '5'='16bit'; '6'='32bit'}
    if (!$choices.ContainsKey($choice)) { exit 1 }
    $Precision = $choices[$choice]
}

if ($Precision -eq '32bit') {
    $runtimeDir = Ensure-Runtime
    $sourceSpec = $models['16bit']
    $source = Join-Path $PSScriptRoot $sourceSpec.File
    Get-VerifiedDownload -Path $source -Url $sourceSpec.Url -Size $sourceSpec.Size `
        -Sha256 $sourceSpec.Sha256 -Label '16-bit source model for FP32 conversion'

    $model = Join-Path $PSScriptRoot 'Qwen2.5-0.5B-Instruct-F32.gguf'
    $expectedF32Size = 1982084896L
    if (!(Test-VerifiedFile -Path $model -Size $expectedF32Size -Sha256 '')) {
        $partial = "$model.download"
        Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
        Write-Host 'Converting the FP16 model to FP32. This needs about 2 GB of additional free disk space.'
        & (Join-Path $runtimeDir 'llama-quantize.exe') $source $partial 'F32' '8'
        if ($LASTEXITCODE -ne 0 -or !(Test-VerifiedFile -Path $partial -Size $expectedF32Size -Sha256 '')) {
            Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
            throw 'FP32 conversion failed. Free about 2 GB of disk space and try again.'
        }
        Move-Item -LiteralPath $partial -Destination $model -Force
    }
    $fileName = 'Qwen2.5-0.5B-Instruct-F32.gguf'
    $port = 8107
} else {
    $spec = $models[$Precision]
    $model = Join-Path $PSScriptRoot $spec.File
    Get-VerifiedDownload -Path $model -Url $spec.Url -Size $spec.Size `
        -Sha256 $spec.Sha256 -Label $Precision
    $runtimeDir = Ensure-Runtime
    $fileName = $spec.File
    $port = $spec.Port
}

$url = "http://127.0.0.1:$port"
$existing = $null
try { $existing = Invoke-RestMethod "$url/props" -TimeoutSec 2 } catch {}
if ($existing) {
    if ([IO.Path]::GetFileName($existing.model_path) -ne $fileName) { throw "Port $port is in use by a different model." }
    Start-Process $url
    exit 0
}

$arguments = "-m `"$model`" --host 127.0.0.1 --port $port --offline -ngl 0 -np 1 -c 32768 -n -1 --context-shift --temp 0.55 --repeat-penalty 1.08"
$serverProcess = Start-Process -FilePath (Join-Path $runtimeDir 'llama-server.exe') -ArgumentList $arguments -WindowStyle Minimized -PassThru
Write-Host 'Loading the model. Keep the minimized llama-server window open while chatting.'
for ($i = 0; $i -lt 300; $i++) {
    if ($serverProcess.HasExited) { throw 'The model server exited. Check its window for details.' }
    try {
        if ((Invoke-RestMethod "$url/health" -TimeoutSec 2).status -eq 'ok') {
            Start-Process $url
            exit 0
        }
    } catch {}
    Start-Sleep -Seconds 1
}
throw 'Model loading timed out. Check the server window and available RAM.'

