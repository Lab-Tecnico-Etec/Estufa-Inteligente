param(
    [Parameter(Mandatory = $true)]
    [string]$ZipPath
)

$ErrorActionPreference = "Stop"
$Repository = "Lab-Tecnico-Etec/Estufa-Inteligente"

if (-not (Test-Path -LiteralPath $ZipPath -PathType Leaf)) {
    throw "ZIP não encontrado: $ZipPath"
}
$ZipFullPath = (Resolve-Path -LiteralPath $ZipPath).Path
$Root = (git rev-parse --show-toplevel 2>$null)
if (-not $Root) {
    throw "Execute este script dentro de um clone Git do repositório $Repository."
}
Set-Location $Root
$Remote = git remote get-url origin
if ($LASTEXITCODE -ne 0 -or $Remote -notmatch "Lab-Tecnico-Etec/Estufa-Inteligente") {
    throw "O repositório remoto origin não corresponde a $Repository."
}
$Branch = git branch --show-current
if ($LASTEXITCODE -ne 0 -or $Branch -ne "main") {
    throw "A branch atual é '$Branch'. Troque para main antes de publicar."
}

$Temp = Join-Path ([IO.Path]::GetTempPath()) ("estufa-midias-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $Temp | Out-Null
try {
    # Valida os caminhos do ZIP antes da extração para impedir Zip Slip,
    # caminhos absolutos, unidades e links simbólicos.
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Archive = [System.IO.Compression.ZipFile]::OpenRead($ZipFullPath)
    try {
        foreach ($Entry in $Archive.Entries) {
            $EntryPath = $Entry.FullName.Replace('\', '/')
            if ([string]::IsNullOrWhiteSpace($EntryPath) -or
                $EntryPath.StartsWith('/') -or
                $EntryPath -match ':' -or
                @($EntryPath.Split('/') | Where-Object { $_ -eq '..' }).Count -gt 0) {
                throw "O ZIP contém caminho absoluto ou traversal: $($Entry.FullName). Nada foi extraído."
            }
            $UnixType = ($Entry.ExternalAttributes -shr 16) -band 0xF000
            if ($UnixType -eq 0xA000) {
                throw "O ZIP contém link simbólico: $($Entry.FullName). Nada foi extraído."
            }
        }
    }
    finally {
        $Archive.Dispose()
    }

    Expand-Archive -LiteralPath $ZipFullPath -DestinationPath $Temp

    $Files = @(Get-ChildItem -LiteralPath $Temp -Recurse -File)
    $Unsupported = @($Files | Where-Object { $_.Extension -notmatch '^\.(jpg|jpeg|mp4)$' })
    if ($Unsupported.Count -gt 0) {
        $Names = ($Unsupported | ForEach-Object { $_.FullName }) -join ", "
        throw "O ZIP contém arquivos não permitidos: $Names. Use somente JPEG e, opcionalmente, um MP4 derivado."
    }
    $Photos = @($Files | Where-Object { $_.Extension -match '^\.(jpg|jpeg)$' } | Sort-Object Name)
    $Videos = @($Files | Where-Object { $_.Extension -match '^\.mp4$' } | Sort-Object Name)
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 })
    if ($Unsupported.Count -gt 0) {
        $Names = ($Unsupported | ForEach-Object { $_.FullName }) -join ", "
        throw "O ZIP contém arquivos não permitidos: $Names. Use somente JPEG e, opcionalmente, um MP4 derivado."
    }
    $Photos = @($Files | Where-Object { $_.Extension -match '^\.(jpg|jpeg)
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)
    $Videos = @($Files | Where-Object { $_.Extension -match '^\.mp4
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)

    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 })
    if ($Unsupported.Count -gt 0) {
        $Names = ($Unsupported | ForEach-Object { $_.FullName }) -join ", "
        throw "O ZIP contém arquivos não permitidos: $Names. Use somente JPEG e, opcionalmente, um MP4 derivado."
    }
    $Photos = @($Files | Where-Object { $_.Extension -match '^\.(jpg|jpeg)
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 })
    if ($Unsupported.Count -gt 0) {
        $Names = ($Unsupported | ForEach-Object { $_.FullName }) -join ", "
        throw "O ZIP contém arquivos não permitidos: $Names. Use somente JPEG e, opcionalmente, um MP4 derivado."
    }
    $Photos = @($Files | Where-Object { $_.Extension -match '^\.(jpg|jpeg)
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)
    $Videos = @($Files | Where-Object { $_.Extension -match '^\.mp4
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)

    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)
    $Videos = @($Files | Where-Object { $_.Extension -match '^\.mp4
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 })
    if ($Unsupported.Count -gt 0) {
        $Names = ($Unsupported | ForEach-Object { $_.FullName }) -join ", "
        throw "O ZIP contém arquivos não permitidos: $Names. Use somente JPEG e, opcionalmente, um MP4 derivado."
    }
    $Photos = @($Files | Where-Object { $_.Extension -match '^\.(jpg|jpeg)
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)
    $Videos = @($Files | Where-Object { $_.Extension -match '^\.mp4
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)

    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)

    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 })
    if ($Unsupported.Count -gt 0) {
        $Names = ($Unsupported | ForEach-Object { $_.FullName }) -join ", "
        throw "O ZIP contém arquivos não permitidos: $Names. Use somente JPEG e, opcionalmente, um MP4 derivado."
    }
    $Photos = @($Files | Where-Object { $_.Extension -match '^\.(jpg|jpeg)
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)
    $Videos = @($Files | Where-Object { $_.Extension -match '^\.mp4
    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
 } | Sort-Object Name)

    # Impede colisões de nomes vindas de subpastas diferentes do ZIP.
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            $Names = ($Duplicates | ForEach-Object { $_.Name }) -join ", "
            throw "O ZIP contém nomes de $($Group.Label) duplicados: $Names. Nada foi publicado."
        }
    }

    if ($Photos.Count -ne 7) {
        throw "Esperadas 7 fotos JPEG; encontradas $($Photos.Count). Nada foi publicado."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua somente um vídeo derivado para publicação; nunca coloque o original neste ZIP."
    }

    $ReadmePath = Join-Path $Root "README.md"
    $Readme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $Readme.Contains($Start) -or -not $Readme.Contains($End)) {
        throw "Marcadores da galeria não encontrados no README.md; nada foi copiado."
    }
    if ($Readme.IndexOf($Start) -ge $Readme.IndexOf($End)) {
        throw "A ordem dos marcadores da galeria está incorreta; nada foi copiado."
    }
    $WorkingChanges = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
        throw "O clone contém alterações locais/staged ou não foi possível verificar o Git. Faça commit ou descarte-as antes da publicação."
    }

    # O vídeo só é aceito após verificação explícita de vídeo legível e zero streams de áudio.
    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar privacidade do vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível. Nada foi publicado."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) {
            throw "Não foi possível verificar as faixas de áudio. Nada foi publicado."
        }
        if ($AudioStreams) {
            throw "O vídeo contém stream de áudio. Gere uma cópia sem áudio antes de publicar. Nada foi publicado."
        }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null

    # Planeja todas as cópias antes de escrever. Nunca sobrescreve conteúdo diferente.
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe uma foto com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            $SourceHash = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
            $DestinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
            if ($SourceHash -ne $DestinationHash) {
                throw "Já existe um vídeo com o mesmo nome e conteúdo diferente: $Destination. Nada foi sobrescrito."
            }
        } else {
            $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination }
        }
    }

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
    }

    $Gallery = [System.Collections.Generic.List[string]]::new()
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/fotos/$EncodedName"
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo]($RelativePath)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $RelativePath = "evidencias/videos/$EncodedName"
        $Gallery.Add("- [Assistir: $($File.Name)]($RelativePath)")
    }

    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace(
        $Readme,
        $Pattern,
        [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock },
        1
    )
    if ($UpdatedReadme -eq $Readme -and $CopyPlan.Count -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }

    Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao preparar arquivos para commit."
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao criar commit."
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no push. Verifique autenticação/permissões e tente novamente."
    }
    Write-Host "Publicação enviada. Confira README.md, evidencias/fotos e evidencias/videos na branch main."
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
