# Evidências em vídeo

O MP4 original foi removido da branch pública porque contém vozes de terceiros. A equipe deve manter o original em armazenamento privado.

A pasta receberá somente um derivado de apresentação **sem stream de áudio**. Não basta reduzir o volume ou silenciar a reprodução: a faixa de áudio deve ser removida do arquivo exportado.

## Gerar a versão pública

Com FFmpeg e FFprobe instalados, execute na raiz do clone:

```powershell
.\scripts\gerar-video-sem-audio.ps1 -InputPath "C:\caminho\privado\video-original.mp4"
```

O script cria `evidencias/videos/estufa-inteligente-sem-audio.mp4`, preserva o original e falha se o arquivo de saída ainda apresentar qualquer stream de áudio.

Depois de conferir visualmente o vídeo, publique apenas o arquivo derivado. Nunca copie o MP4 original para esta pasta.
