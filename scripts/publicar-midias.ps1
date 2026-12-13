param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$ZipPath
)

$ErrorActionPreference = "Stop"
$Repository = "Lab-Tecnico-Etec/Estufa-Inteligente"
$MaxEntries = 32
$MaxExpandedBytes = 250MB
$MaxSingleFileBytes = 200MB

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
if ($LASTEXITCODE -ne 0 -or $Remote -notmatch 'github\.com[:/]Lab-Tecnico-Etec/Estufa-Inteligente(?:\.git)?$') {
    throw "O repositório remoto origin não corresponde a $Repository."
}
$Branch = git branch --show-current
if ($LASTEXITCODE -ne 0 -or $Branch -ne "main") {
    throw "A branch atual é '$Branch'. Troque para main antes de publicar."
}
$WorkingChanges = @(git status --porcelain)
if ($LASTEXITCODE -ne 0 -or $WorkingChanges.Count -gt 0) {
    throw "O clone contém alterações locais/staged. Faça commit ou descarte-as antes da publicação."
}

$Temp = Join-Path ([IO.Path]::GetTempPath()) ("estufa-midias-" + [guid]::NewGuid().ToString("N"))
$CreatedFiles = New-Object System.Collections.Generic.List[string]
$ReadmePath = Join-Path $Root "README.md"
$OriginalReadme = Get-Content -LiteralPath $ReadmePath -Raw -Encoding UTF8
$ReadmeChanged = $false
$CommitCreated = $false
New-Item -ItemType Directory -Path $Temp | Out-Null

try {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Archive = [System.IO.Compression.ZipFile]::OpenRead($ZipFullPath)
    try {
        if ($Archive.Entries.Count -gt $MaxEntries) {
            throw "O ZIP excede o limite de $MaxEntries entradas."
        }
        $ExpandedBytes = [int64]0
        $SeenPaths = @{}
        foreach ($Entry in $Archive.Entries) {
            $EntryPath = $Entry.FullName.Replace('\', '/')
            if ([string]::IsNullOrWhiteSpace($EntryPath) -or
                $EntryPath.StartsWith('/') -or
                $EntryPath -match ':' -or
                $EntryPath -match '[\x00-\x1F]' -or
                @($EntryPath.Split('/') | Where-Object { $_ -eq '..' -or $_ -eq '.' }).Count -gt 0) {
                throw "O ZIP contém caminho inválido ou traversal: $($Entry.FullName)."
            }
            $UnixType = ($Entry.ExternalAttributes -shr 16) -band 0xF000
            if ($UnixType -eq 0xA000) {
                throw "O ZIP contém link simbólico: $($Entry.FullName)."
            }
            $CanonicalPath = $EntryPath.TrimEnd('/').ToLowerInvariant()
            if ($CanonicalPath -and $SeenPaths.ContainsKey($CanonicalPath)) {
                throw "O ZIP contém caminhos duplicados ou colisões de maiúsculas/minúsculas: $($Entry.FullName)."
            }
            if ($CanonicalPath) { $SeenPaths[$CanonicalPath] = $true }
            if (-not $Entry.FullName.EndsWith('/')) {
                if ($Entry.Length -gt $MaxSingleFileBytes) {
                    throw "Arquivo excede o limite de 200 MB: $($Entry.FullName)."
                }
                $ExpandedBytes += [int64]$Entry.Length
                if ($ExpandedBytes -gt $MaxExpandedBytes) {
                    throw "O conteúdo descompactado excede o limite de 250 MB."
                }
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
        throw "O ZIP contém arquivos não permitidos. Use somente JPEG e, opcionalmente, um MP4 derivado."
    }
    $Photos = @($Files | Where-Object { $_.Extension -match '^\.(jpg|jpeg)$' } | Sort-Object Name)
    $Videos = @($Files | Where-Object { $_.Extension -match '^\.mp4$' } | Sort-Object Name)
    foreach ($Group in @(
        @{ Label = "fotos"; Items = $Photos },
        @{ Label = "vídeos"; Items = $Videos }
    )) {
        $Duplicates = @($Group.Items | Group-Object { $_.Name.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 })
        if ($Duplicates.Count -gt 0) {
            throw "O ZIP contém nomes de $($Group.Label) duplicados em subpastas."
        }
    }
    if ($Photos.Count -ne 7) {
        throw "Esperadas exatamente 7 fotos JPEG; encontradas $($Photos.Count)."
    }
    if ($Videos.Count -gt 1) {
        throw "Inclua no máximo um vídeo derivado; nunca coloque o original neste ZIP."
    }

    foreach ($Photo in $Photos) {
        $Stream = [IO.File]::OpenRead($Photo.FullName)
        try {
            if ($Stream.Length -lt 3) { throw "JPEG inválido ou truncado: $($Photo.Name)." }
            $Header = New-Object byte[] 3
            [void]$Stream.Read($Header, 0, 3)
            if ($Header[0] -ne 0xFF -or $Header[1] -ne 0xD8 -or $Header[2] -ne 0xFF) {
                throw "Assinatura JPEG inválida: $($Photo.Name)."
            }
        }
        finally { $Stream.Dispose() }
    }

    $Start = "<!-- GALERIA-ESTUFA-INICIO -->"
    $End = "<!-- GALERIA-ESTUFA-FIM -->"
    if (-not $OriginalReadme.Contains($Start) -or -not $OriginalReadme.Contains($End) -or
        $OriginalReadme.IndexOf($Start) -ge $OriginalReadme.IndexOf($End)) {
        throw "Marcadores da galeria ausentes ou fora de ordem no README.md."
    }

    if ($Videos.Count -eq 1) {
        if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) {
            throw "FFprobe é obrigatório para verificar o vídeo antes da publicação."
        }
        $VideoStreams = & ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0 -or -not $VideoStreams) {
            throw "O arquivo não contém uma faixa de vídeo legível."
        }
        $AudioStreams = & ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$($Videos[0].FullName)"
        if ($LASTEXITCODE -ne 0) { throw "Não foi possível verificar as faixas de áudio." }
        if ($AudioStreams) { throw "O vídeo contém áudio. Gere uma cópia sem áudio antes de publicar." }
    }

    $PhotoDir = Join-Path $Root "evidencias/fotos"
    $VideoDir = Join-Path $Root "evidencias/videos"
    New-Item -ItemType Directory -Force -Path $PhotoDir, $VideoDir | Out-Null
    $CopyPlan = @()
    foreach ($File in $Photos) {
        $Destination = Join-Path $PhotoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            if ((Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash -ne
                (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash) {
                throw "Já existe foto com mesmo nome e conteúdo diferente: $Destination."
            }
        } else { $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination } }
    }
    foreach ($File in $Videos) {
        $Destination = Join-Path $VideoDir $File.Name
        if (Test-Path -LiteralPath $Destination -PathType Leaf) {
            if ((Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash -ne
                (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash) {
                throw "Já existe vídeo com mesmo nome e conteúdo diferente: $Destination."
            }
        } else { $CopyPlan += [pscustomobject]@{ Source = $File.FullName; Destination = $Destination } }
    }

    $Gallery = New-Object System.Collections.Generic.List[string]
    $Gallery.Add("### Fotografias do protótipo")
    $Gallery.Add("")
    foreach ($File in $Photos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $Gallery.Add("**$($File.Name)**")
        $Gallery.Add("")
        $Gallery.Add("![Foto do protótipo](evidencias/fotos/$EncodedName)")
        $Gallery.Add("")
    }
    $Gallery.Add("### Vídeos de demonstração")
    $Gallery.Add("")
    foreach ($File in $Videos) {
        $EncodedName = [uri]::EscapeDataString($File.Name)
        $Gallery.Add("- [Assistir: $($File.Name)](evidencias/videos/$EncodedName)")
    }
    $GalleryBlock = $Start + [Environment]::NewLine + ($Gallery -join [Environment]::NewLine) + [Environment]::NewLine + $End
    $Pattern = "(?s)" + [regex]::Escape($Start) + ".*?" + [regex]::Escape($End)
    $UpdatedReadme = [regex]::Replace($OriginalReadme, $Pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $GalleryBlock }, 1)

    foreach ($Item in $CopyPlan) {
        Copy-Item -LiteralPath $Item.Source -Destination $Item.Destination
        $CreatedFiles.Add($Item.Destination)
        if ((Get-FileHash -LiteralPath $Item.Source -Algorithm SHA256).Hash -ne
            (Get-FileHash -LiteralPath $Item.Destination -Algorithm SHA256).Hash) {
            throw "Falha na verificação SHA-256 após copiar: $($Item.Destination)."
        }
    }
    if ($UpdatedReadme -ne $OriginalReadme) {
        Set-Content -LiteralPath $ReadmePath -Value $UpdatedReadme -Encoding UTF8
        $ReadmeChanged = $true
    }

    git add README.md evidencias/fotos evidencias/videos
    if ($LASTEXITCODE -ne 0) { throw "Falha ao preparar arquivos para commit." }
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "As mídias e a galeria já estão publicadas; nenhuma alteração nova."
        return
    }
    git commit -m "evidencias: publicar galeria de fotos e videos"
    if ($LASTEXITCODE -ne 0) { throw "Falha ao criar commit." }
    $CommitCreated = $true
    git push origin main
    if ($LASTEXITCODE -ne 0) {
        throw "Commit criado localmente, mas o push falhou. Verifique autenticação/permissões e envie main."
    }
    Write-Host "Publicação enviada e hashes conferidos. Confira README.md e evidencias/ na branch main."
}
catch {
    if (-not $CommitCreated) {
        if ($ReadmeChanged) {
            Set-Content -LiteralPath $ReadmePath -Value $OriginalReadme -Encoding UTF8
        }
        foreach ($Path in $CreatedFiles) {
            if (Test-Path -LiteralPath $Path -PathType Leaf) { Remove-Item -LiteralPath $Path -Force }
        }
        git reset --quiet
    }
    throw
}
finally {
    if (Test-Path -LiteralPath $Temp) {
        Remove-Item -LiteralPath $Temp -Recurse -Force
    }
}
