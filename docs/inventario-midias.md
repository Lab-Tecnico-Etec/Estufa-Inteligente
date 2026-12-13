# Inventário de mídias — Estufa Inteligente

**Conferência da branch `main`:** 13/12/2026 — sete fotografias JPEG publicadas; nenhum arquivo MP4 presente em `evidencias/videos/`. O inventário descreve o estado atual do repositório; deverá ser atualizado novamente quando o derivado sem áudio for publicado.

## Pacote recebido

O pacote original recebido pela equipe continha sete fotografias JPEG e um vídeo MP4. As sete fotos permanecem publicadas. O vídeo original foi removido da branch pública porque contém vozes de terceiros.

### Fotografias publicadas

- `WhatsApp Image 2026-12-03 at 18.39.18 (1).jpeg`
- `WhatsApp Image 2026-12-03 at 18.39.18.jpeg`
- `WhatsApp Image 2026-12-03 at 18.45.33.jpeg`
- `WhatsApp Image 2026-12-03 at 21.48.03 (1).jpeg`
- `WhatsApp Image 2026-12-03 at 21.48.03.jpeg`
- `WhatsApp Image 2026-12-03 at 21.48.04 (1).jpeg`
- `WhatsApp Image 2026-12-03 at 21.48.04.jpeg`

Todas estão em [`evidencias/fotos/`](../evidencias/fotos/).

## Vídeo e privacidade

- **Arquivo original:** recebido e analisado anteriormente; removido da branch pública `main` porque contém vozes de terceiros.
- **Guarda do original:** deve permanecer em armazenamento privado controlado pela equipe. Não republicar o arquivo original.
- **Derivado público:** ainda não gerado nem publicado.
- **Requisito obrigatório:** a versão de apresentação deve ser exportada sem faixa de áudio (sem stream de áudio, não apenas volume reduzido) e verificada antes do upload.
- **Procedimento:** usar `scripts/gerar-video-sem-audio.ps1` com uma cópia privada do MP4 original. O script preserva o original e usa FFmpeg/FFprobe para remover e verificar a faixa de áudio.
- **Destino após validação:** `evidencias/videos/`.

## Identificação visual preliminar das fotografias

| Arquivo | O que é possível observar |
|---|---|
| `WhatsApp Image 2026-12-03 at 18.39.18 (1).jpeg` | Vista frontal da maquete da estufa. |
| `WhatsApp Image 2026-12-03 at 18.39.18.jpeg` | Vista frontal mais ampla da estrutura e do cultivo representado. |
| `WhatsApp Image 2026-12-03 at 18.45.33.jpeg` | Vista superior/lateral da maquete e da montagem eletrônica ao lado. |
| `WhatsApp Image 2026-12-03 at 21.48.03 (1).jpeg` | Visão geral do protótipo sobre a bancada, com computador ao fundo. |
| `WhatsApp Image 2026-12-03 at 21.48.03.jpeg` | Vista interna da maquete e dos elementos que representam o cultivo. |
| `WhatsApp Image 2026-12-03 at 21.48.04 (1).jpeg` | Detalhe da protoboard, jumpers e componentes de sinalização. |
| `WhatsApp Image 2026-12-03 at 21.48.04.jpeg` | Detalhe da placa Arduino UNO, protoboard e ligações. |

As legendas descrevem apenas o conteúdo visual; não comprovam acionamento da bomba, calibração ou resultados quantitativos.

## Leitura visual e limites

As fotos mostram a maquete, a montagem em protoboard, uma placa Arduino UNO conectada por USB, jumpers, dois LEDs e um componente visualmente compatível com buzzer. Um módulo auxiliar aparece ligado por fios, mas seu modelo e função não podem ser confirmados somente pela imagem.

Não é possível determinar com segurança todas as conexões, tensões, alimentação, modelos de módulos ou bornes do relé pelas fotografias.

## Resultado funcional informado

A equipe relatou que o protótipo funcionou perfeitamente. Esse registro é uma declaração da equipe e não uma validação independente. Não há dados numéricos de ensaio anexados neste inventário.
