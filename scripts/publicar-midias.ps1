param(
    [Parameter(Mandatory = $true)]
    [string]$ZipPath
)
$ErrorActionPreference = "Stop"
$Repository = "Lab-Tecnico-Etec/Estufa-Inteligente"
if (-not (Test-Path -LiteralPath $ZipPath -PathType Leaf)) { throw "ZIP não encontrado: $ZipPath" }
$Root = (git rev-parse --show-toplevel 2>$null)
if (-not $Root) { throw "Execute este script dentro de um clone Git do repositório $Repository." }
Set-Location $Root
$Remote = git remote get-url origin
if ($Remote -notmatch "Lab-Tecnico-Etec/Estufa-Inteligente") { throw "O repositório remoto origin não corresponde a $Repository." }
$Branch = git branch --show-current
if ($Branch -ne "main") { throw "A branch atual é '$Branch'. Troque para main antes de publicar." }
$Temp = Join-Path ([IO.Path]::GetTempPath()) ("estufa-midias-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $Temp | Out-Null
try {
    Expand-Archive -LiteralPath (Resolve-Path $ZipPath) -DestinationPath $Temp
    $Files = Get-ChildItem -LiteralPath $Temp -Recurse -File
    $Photos = @($Files | Where-Object { $_.Extension -match '^\.(jpg|jpeg)$' } | Sort-Object Name)
    $Videos = @($Files | Where-Object { $_.Extension -match '^\.mp4
    if ($Photos.Count -ne 7) { throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado." }
    if ($Videos.Count -gt 1) { throw "Inclua somente o vídeo derivado para publicação; nunca coloque o original neste ZIP." }

    # Verifica o README e o estado do clone antes de copiar qualquer mídia.
    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged. Faça commit ou descarte-as antes da publicação para evitar incluir arquivos alheios."
    }

    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) { throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação." }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) { throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado." }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) { throw "Não foi possível verificar o vídeo. Nada foi publicado." }
        if ($AudioStreams) { throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado." }
    }
    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null
    foreach ($File in $Photos) { Copy-Item -LiteralPath $File.FullName -Destination (Join-Path $PhotoDir $File.Name) -Force }
    foreach ($File in $Videos) { Copy-Item -LiteralPath $File.FullName -Destination (Join-Path $VideoDir $File.Name) -Force }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do prototipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do prototipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Videos de demonstracao")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $Readme = [regex]::Replace($Readme, $Pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock }, 1)
    Set-Content -LiteralPath $ReadmePath -Value $Readme -Encoding UTF8

    git add README.md evidencias/fotos evidencias/videos
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) { Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."; exit 0 }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) { throw "Falha ao criar commit." }
    git push origin main
    if ($LASTEXITCODE -ne 0) { throw "Falha no push. Verifique autenticação/permissões e tente novamente." }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) { Remove-Item -LiteralPath $Temp -Recurse -Force }
}
 } | Sort-Object Name)
    if ($Photos.Count -ne 7) { throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado." }
    if ($Videos.Count -gt 1) { throw "Inclua somente o vídeo derivado para publicação; nunca coloque o original neste ZIP." }
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) { throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação." }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) { throw "Não foi possível verificar o vídeo. Nada foi publicado." }
        if ($AudioStreams) { throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado." }
    }
    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null
    foreach ($File in $Photos) { Copy-Item -LiteralPath $File.FullName -Destination (Join-Path $PhotoDir $File.Name) -Force }
    foreach ($File in $Videos) { Copy-Item -LiteralPath $File.FullName -Destination (Join-Path $VideoDir $File.Name) -Force }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do prototipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do prototipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Videos de demonstracao")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) { throw "Marcadores da galeria não encontrados no README.md; nenhum commit foi criado." }
    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $Readme = [regex]::Replace($Readme, $Pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock }, 1)
    Set-Content -LiteralPath $ReadmePath -Value $Readme -Encoding UTF8

    git add README.md evidencias/fotos evidencias/videos
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) { Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."; exit 0 }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) { throw "Falha ao criar commit." }
    git push origin main
    if ($LASTEXITCODE -ne 0) { throw "Falha no push. Verifique autenticação/permissões e tente novamente." }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) { Remove-Item -LiteralPath $Temp -Recurse -Force }
}
