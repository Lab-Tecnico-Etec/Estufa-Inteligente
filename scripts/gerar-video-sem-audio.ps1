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
$OutputFull = [IO.Path]::GetFullPath($OutputPath)
if ([IO.Path]::GetExtension($OutputFull) -ine ".mp4") {
    throw "O arquivo de saída precisa usar a extensão .mp4."
}
$OutputDir = Split-Path -Parent $OutputFull
$OriginalHashBefore = (Get-FileHash -LiteralPath $InputFull -Algorithm SHA256).Hash

if ([string]::Equals($InputFull, $OutputFull, [StringComparison]::OrdinalIgnoreCase)) {
    throw "A saída não pode sobrescrever o original."
}
if (Test-Path -LiteralPath $OutputFull) {
    throw "O destino já existe. Escolha outro OutputPath ou mova o arquivo existente; nada foi sobrescrito."
}
if (-not (Test-Path -LiteralPath $OutputDir -PathType Container)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

# Confirma que a origem contém uma faixa de vídeo legível.
$ProbeInput = & ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=noprint_wrappers=1:nokey=1 "$InputFull"
if ($LASTEXITCODE -ne 0 -or -not $ProbeInput) {
    throw "FFprobe não conseguiu identificar uma faixa de vídeo válida no original."
}

# Produz primeiro um arquivo temporário. O original nunca é alterado.
$TempOutput = Join-Path $OutputDir ([IO.Path]::GetFileNameWithoutExtension($OutputFull) + "." + [guid]::NewGuid().ToString("N") + ".partial.mp4")
try {
    # Mapeia somente a primeira faixa de vídeo: áudio, legendas, dados,
    # capítulos e metadados globais não são levados para o derivado.
    & ffmpeg -hide_banner -y -i "$InputFull" -map 0:v:0 -c:v libx264 -preset medium -crf 20 -an -sn -dn -map_metadata -1 -map_metadata:s -1 -map_chapters -1 -movflags +faststart "$TempOutput"
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $TempOutput -PathType Leaf)) {
        throw "Falha ao gerar o MP4 temporário sem áudio."
    }

    # Confirma faixa de vídeo válida e ausência total de faixas de áudio.
    $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index,codec_name,width,height -of default=noprint_wrappers=1 "$TempOutput"
    if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
        throw "A verificação não encontrou uma faixa de vídeo válida na saída."
    }

    $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$TempOutput"
    if ($LASTEXITCODE -ne 0) {
        throw "Não foi possível verificar as faixas de áudio da saída."
    }
    if ($AudioStreams) {
        throw "A verificação detectou áudio no arquivo derivado."
    }

    # Só publica o nome final depois de todas as verificações passarem.
    if ((Get-FileHash -LiteralPath $InputFull -Algorithm SHA256).Hash -ne $OriginalHashBefore) {
        throw "O arquivo original mudou durante o processamento; saída descartada."
    }
    # File.Move falha se outro arquivo surgir no destino após a checagem inicial.
    [IO.File]::Move($TempOutput, $OutputFull)
    Write-Host "Vídeo sem áudio gerado e verificado:"
    Write-Host $OutputFull
    Write-Host $VideoStreams
    Write-Host "Verificação de áudio: nenhum stream de áudio encontrado."
    Write-Host "Áudio, legendas, dados, capítulos e metadados globais não foram copiados."
    Write-Host "O arquivo original foi preservado."
}
finally {
    if (Test-Path -LiteralPath $TempOutput) {
        Remove-Item -LiteralPath $TempOutput -Force
    }
}
