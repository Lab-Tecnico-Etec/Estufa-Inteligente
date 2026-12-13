param(
    [Parameter(Mandatory = $true)]
    [string]$InputPath,

    [string]$OutputPath = "evidencias/videos/estufa-inteligente-sem-audio.mp4"
)

$ErrorActionPreference = "Stop"

function Assert-Command([string]$Name) {
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "Comando '$Name' não encontrado. Instale FFmpeg/FFprobe e adicione-os ao PATH."
    }
}

Assert-Command "ffmpeg"
Assert-Command "ffprobe"

if (-not (Test-Path -LiteralPath $InputPath -PathType Leaf)) {
    throw "Arquivo original não encontrado: $InputPath"
}

$InputFull = (Resolve-Path -LiteralPath $InputPath).Path
$OutputFull = [IO.Path]::GetFullPath((Join-Path (Get-Location).Path $OutputPath))
$OutputDir = Split-Path -Parent $OutputFull

if ($InputFull -eq $OutputFull) {
    throw "A saída não pode sobrescrever o original."
}

if (-not (Test-Path -LiteralPath $OutputDir -PathType Container)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

# Garante que o arquivo de origem é um vídeo legível antes de converter.
$ProbeInput = & ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=noprint_wrappers=1:nokey=1 "$InputFull"
if ($LASTEXITCODE -ne 0 -or -not $ProbeInput) {
    throw "FFprobe não conseguiu identificar uma faixa de vídeo válida no original."
}

# -an remove a faixa de áudio do contêiner; o original não é modificado.
& ffmpeg -hide_banner -y -i "$InputFull" -map 0:v:0 -c:v libx264 -preset medium -crf 20 -an -movflags +faststart "$OutputFull"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $OutputFull -PathType Leaf)) {
    throw "Falha ao gerar o MP4 sem áudio."
}

# Verificação obrigatória: a saída não pode conter nenhum stream de áudio.
$AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$OutputFull"
if ($LASTEXITCODE -ne 0) {
    throw "Não foi possível verificar o arquivo de saída."
}
if ($AudioStreams) {
    Remove-Item -LiteralPath $OutputFull -Force
    throw "A verificação detectou áudio no arquivo de saída. O arquivo foi removido."
}

$VideoInfo = & ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,width,height -of default=noprint_wrappers=1 "$OutputFull"
Write-Host "Vídeo sem áudio gerado e verificado:"
Write-Host $OutputFull
Write-Host $VideoInfo
Write-Host "Verificação de áudio: nenhum stream de áudio encontrado."
Write-Host "O arquivo original foi preservado."
