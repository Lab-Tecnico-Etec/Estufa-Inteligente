# Inventário de mídias — Estufa Inteligente

## Pacote recebido

O pacote recebido contém sete fotografias JPEG e o vídeo original MP4. Os nomes originais foram preservados. Os oito arquivos foram conferidos e publicados no repositório.

### Fotografias

- `WhatsApp Image 2026-12-03 at 18.39.18 (1).jpeg`
- `WhatsApp Image 2026-12-03 at 18.39.18.jpeg`
- `WhatsApp Image 2026-12-03 at 18.45.33.jpeg`
- `WhatsApp Image 2026-12-03 at 21.48.03 (1).jpeg`
- `WhatsApp Image 2026-12-03 at 21.48.03.jpeg`
- `WhatsApp Image 2026-12-03 at 21.48.04 (1).jpeg`
- `WhatsApp Image 2026-12-03 at 21.48.04.jpeg`

#### Identificação visual preliminar (ordem dos arquivos)

| Arquivo | O que é possível observar |
|---|---|
| `WhatsApp Image 2026-12-03 at 18.39.18 (1).jpeg` | Vista frontal da maquete da estufa. |
| `WhatsApp Image 2026-12-03 at 18.39.18.jpeg` | Vista frontal mais ampla da estrutura e do cultivo representado. |
| `WhatsApp Image 2026-12-03 at 18.45.33.jpeg` | Vista superior/lateral da maquete e da montagem eletrônica ao lado. |
| `WhatsApp Image 2026-12-03 at 21.48.03 (1).jpeg` | Visão geral do protótipo sobre a bancada, com computador ao fundo. |
| `WhatsApp Image 2026-12-03 at 21.48.03.jpeg` | Vista interna da maquete e dos elementos que representam o cultivo. |
| `WhatsApp Image 2026-12-03 at 21.48.04 (1).jpeg` | Detalhe da protoboard, jumpers e componentes de sinalização. |
| `WhatsApp Image 2026-12-03 at 21.48.04.jpeg` | Detalhe da placa Arduino UNO, protoboard e ligações. |

As legendas acima descrevem apenas o conteúdo visual. Não afirmam que uma fotografia específica comprova acionamento da bomba, calibração ou resultado quantitativo.

## Vídeo

- Original: removido da branch pública `main` porque contém vozes de terceiros. A equipe deve manter o original em armazenamento privado.
- Versão pública: ainda pendente de edição e publicação sem faixa de áudio.
- **Tratamento de áudio / privacidade:** a gravação contém áudio de outras pessoas. Para a versão pública de apresentação, publicar uma cópia sem faixa de áudio (silenciada), evitando expor vozes de terceiros. Manter o MP4 original preservado como evidência restrita à equipe; não o usar como versão pública enquanto contiver essas vozes.

## Leitura visual das fotografias

A inspeção das sete fotografias permite registrar:

- Maquete física da estufa, com estrutura em formato de abrigo e representação interna do cultivo.
- Montagem eletrônica em protoboard.
- Placa Arduino UNO conectada por USB.
- Jumpers e componentes discretos na protoboard.
- Dois LEDs visíveis (um verde e um vermelho) e um componente sonoro circular compatível visualmente com buzzer.
- Uma pequena placa/módulo auxiliar aparece conectada por fios; o modelo e a função não podem ser confirmados apenas pela foto.

As fotografias não permitem seguir com segurança cada fio nem identificar com certeza os modelos, tensões, alimentação e bornes do relé. O diagrama em `hardware-base.md` continua derivado do firmware, e não de uma reconstrução presumida das fotos.

## Resultado funcional informado

A equipe informou que o projeto funcionou perfeitamente. As fotos e o vídeo documentam a montagem e a demonstração, mas não substituem medições, logs ou um protocolo quantitativo de testes.

## Situação de publicação

- [x] ZIP recebido e conferido (7 fotos + vídeo original).
- [x] Sete fotografias JPEG publicadas em `evidencias/fotos/`.
- [x] MP4 original removido do repositório público por privacidade.
- [ ] Publicar a cópia sem áudio como versão pública de apresentação.
- [x] Remover o MP4 original da branch pública para impedir a exposição das vozes de terceiros.
- [x] Definir o áudio original como material privado da equipe.

A publicação foi conferida na árvore da branch `main` (commit `f95f3d32c29dc8ff33bce176dde16afa9fb6e336`): sete JPEGs em `evidencias/fotos/` e um MP4 original em `evidencias/videos/`. A galeria do README referencia os sete arquivos.

## Legendas

As legendas finais devem ser adicionadas após confirmação da equipe sobre o que cada registro demonstra (montagem, teste, simulação ou apresentação). Não atribuir datas de teste ou resultados que não estejam comprovados pelos arquivos.
