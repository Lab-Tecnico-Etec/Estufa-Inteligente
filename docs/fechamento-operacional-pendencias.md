# Fechamento operacional — pendências externas

**Revisão:** 13/12/2026  
**Branch:** `main`  
**Estado:** documentação e preparação concluídas; aceite final bloqueado por evidências que precisam ser produzidas na montagem real e pelo arquivo privado de vídeo.

Este documento transforma as pendências do checklist em entregas objetivas. Não substitui os ensaios nem autoriza energizar a montagem.

## 1. O que já está entregue no repositório

- README de apresentação com arquitetura, funcionamento, limitações e galeria.
- Sete fotografias publicadas e referenciadas.
- Firmware original preservado.
- Mapeamento de sinais e esquema lógico SVG explicitamente preliminar.
- Inventário de mídias e proteção de privacidade: o vídeo original com vozes não está na branch pública.
- Revisão estática do firmware, plano T01–T14 e registro D01–D05.
- Scripts para derivar vídeo sem áudio e publicar mídia com validações de integridade.
- Checklist com gates separados para apresentação e validação técnica.

## 2. Entregas necessárias para fechar apresentação

| Entrega | Procedimento | Evidência de aceite |
|---|---|---|
| Vídeo público sem vozes | Executar `scripts/gerar-video-sem-audio.ps1` em Windows com PowerShell, FFmpeg e FFprobe, usando cópia privada do original | MP4 derivado; FFprobe confirma pelo menos um stream de vídeo e zero streams de áudio |
| Publicação do derivado | Executar `scripts/publicar-midias.ps1` em clone limpo da branch `main` | Commit com MP4 sem áudio em `evidencias/videos/`, inventário e galeria atualizados |
| Validação do publicador | Executar o script em PowerShell real | Log de execução bem-sucedida; revisão estática não conta como execução |

**Privacidade:** nunca adicionar o MP4 original com vozes à branch pública. Se a equipe optar por não publicar vídeo, registrar essa decisão formalmente e ajustar o critério P03 com aprovação do responsável pelo projeto.

## 3. Decisões que a equipe precisa registrar

Preencher responsável, data, opção escolhida e justificativa no arquivo `docs/decisoes-tecnicas-pendentes.md`.

- **D01 — Timeout da bomba:** manter bloqueio até reset, permitir reconhecimento manual após inspeção, ou documentar outra política.
- **D02 — Falha DHT11:** manter telemetria sem bloquear irrigação, bloquear irrigação em qualquer falha, ou outra política.
- **D03 — Leitura inválida do solo:** manter percentual serial atual ou exibir estado indisponível, ou outra política.
- **D04 — Calibração:** manter 800/350 após medições documentadas ou recalibrar com a montagem real.
- **D05 — Hardware físico:** identificar modelo/pinagem do sensor de solo, versão do DHT11, módulo e tensão do relé, bomba (tensão/corrente), fonte, contatos COM/NO/NC, alimentação/GND, drivers e proteções.

Nenhuma dessas respostas pode ser inferida de fotografias ou do firmware. Não modificar a lógica funcional antes da aprovação dos responsáveis.

## 4. Validação técnica obrigatória

1. Confirmar a montagem e revisar alimentação, tensões, correntes, contatos do relé, isolamento e proteção contra umidade com pessoa qualificada.
2. Produzir diagrama elétrico fiel à montagem real. O SVG existente é apenas lógico/preliminar.
3. Compilar `firmware/estufa_inteligente.ino` para Arduino UNO e registrar versões da Arduino IDE/core e biblioteca DHT, além do log.
4. Executar T01–T14 conforme `docs/plano-ensaios-quantitativos-proteus.md`, registrando cinco repetições por condição quando aplicável, dados brutos, duração dos ciclos, responsáveis, data e setup.
5. Anexar evidências e registrar divergências; não substituir medições por valores esperados.
6. Proteus é condicional: executar apenas se exigido e se o projeto/modelos estiverem disponíveis; registrar versão, arquivos e limitações.

## 5. Critérios de encerramento

- **Apresentação concluída:** P01–P06 resolvidos, incluindo P03 por vídeo sem áudio verificado ou decisão formal aprovada de não publicar vídeo; execução real dos scripts documentada.
- **Validação técnica concluída:** T01–T07 resolvidos e segurança elétrica confirmada. T08 (Proteus) somente se exigido.
- **Release 1.0.0:** não criar tag nem declarar versão tecnicamente validada antes desses critérios.

## 6. Estado desta revisão

Não foi possível concluir os itens que exigem o original privado do vídeo, acesso à montagem física, aprovação da equipe ou execução em ambiente Windows/Arduino. Esses itens são dependências reais, não tarefas que possam ser resolvidas por edição documental. O firmware não foi alterado nesta revisão.
