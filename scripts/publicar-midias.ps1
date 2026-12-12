param(
    [Parameter(Mandatory = $true)]
    [string]$ZipPath
)

$ErrorActionPreference = "Stop"
$Repository = "Lab-Tecnico-Etec/Estufa-Inteligente"

if (-not (Test-Path -LiteralPath $ZipPath -PathType Leaf)) {
    throw "ZIP não encontrado: $ZipPath"
}

$Root = (git rev-parse --show-toplevel 2>$null)
if (-not $Root) {
    throw "Execute este script dentro de um clone Git do repositório $Repository."
}
Set-Location $Root

$Remote = git remote get-url origin
if ($Remote -notmatch "Lab-Tecnico-Etec/Estufa-Inteligente") {
    throw "O repositório remoto origin não corresponde a $Repository."
}

$Branch = git branch --show-current
if ($Branch -ne "main") {
    throw "A branch atual é '$Branch'. Troque para main antes de publicar."
}

$Temp = Join-Path ([IO.Path]::GetTempPath()) ("estufa-midias-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $Temp | Out-Null

try {
    Expand-Archive -LiteralPath (Resolve-Path $ZipPath) -DestinationPath $Temp
    $Files = Get-ChildItem -LiteralPath $Temp -Recurse -File

    $Photos = @($Files | Where-Object { $_.Extension -match '^\.(jpg|jpeg)$' })
    $Videos = @($Files | Where-Object { $_.Extension -eq '.mp4' })

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -ne 2) {
        throw "Esperados 2 vídeos MP4 (original e sem áudio); encontrados $($Videos.Count). Nada foi publicado."
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    foreach ($File in $Photos) {
        Copy-Item -LiteralPath $File.FullName -Destination (Join-Path $PhotoDir $File.Name) -Force
    }
    foreach ($File in $Videos) {
        Copy-Item -LiteralPath $File.FullName -Destination (Join-Path $VideoDir $File.Name) -Force
    }

    git add evidencias/fotos evidencias/videos
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Os arquivos já estão versionados; nenhuma alteração nova para publicar."
        exit 0
    }

    git commit -m "evidencias: publicar fotos e videos do prototipo"
    if ($LASTEXITCODE -ne 0) { throw "Falha ao criar commit." }

    git push origin main
    if ($LASTEXITCODE -ne 0) { throw "Falha no push. Verifique autenticação/permissões e tente novamente." }

    Write-Host "Publicação enviada. Confira a árvore da branch main antes de encerrar a issue."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
