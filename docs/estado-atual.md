# Estado atual do projeto

**Atualizado em:** 13/12/2026  
**Repositório:** [Lab-Tecnico-Etec/Estufa-Inteligente](https://github.com/Lab-Tecnico-Etec/Estufa-Inteligente)  
**Branch principal:** `main`

## Resumo executivo

O repositório público reúne firmware, sete fotografias, documentação de hardware, esquema lógico preliminar, revisão estática e protocolos de validação. A equipe relatou funcionamento satisfatório do protótipo. Esse relato não substitui medições nem testes independentes.

**Privacidade do vídeo:** o MP4 original com vozes de terceiros foi removido da branch pública. A cópia sem áudio ainda não foi gerada nem publicada. O original deve permanecer sob guarda privada da equipe.

## Entregas publicadas

- [x] Repositório público e README de apresentação.
- [x] Firmware original em `firmware/estufa_inteligente.ino`.
- [x] Sete fotografias JPEG em `evidencias/fotos/`.
- [x] Composição nominal da equipe conferida no cadastro institucional.
- [x] Mapeamento de hardware derivado do firmware.
- [x] Esquema lógico SVG, identificado como preliminar.
- [x] Inventário de mídias e política de privacidade do vídeo.
- [x] Revisão estática do firmware e matriz de testes.
- [x] Registro de decisões técnicas pendentes.
- [x] Protocolo de ensaios quantitativos e roteiro de simulação Proteus.
- [x] Issue de acompanhamento atualizada.
- [x] Scripts de mídia revisados estaticamente: validação de vídeo/áudio, proteção contra sobrescrita e pré-condições de publicação.
- [x] Script de publicação reforçado para não sobrescrever evidências existentes com mesmo nome e conteúdo diferente (comparação SHA-256); arquivos idênticos são reutilizados.
- [x] Script de publicação reforçado para rejeitar nomes de mídia duplicados em subpastas diferentes do ZIP, evitando colisão de destino e sobrescrita durante a cópia.
- [x] Hardware-base e esquema SVG esclarecem que D4 é uma saída reservada/silenciada e que a presença física do buzzer não foi confirmada.
- [x] Esquema SVG revisado para destacar o caráter preliminar, identificar sinais como associações lógicas (não fios físicos) e representar relé–carga como relação funcional tracejada.
- [x] Checklist de entrega com critérios verificáveis e gates de release.
- [x] Inventário de mídias comparado à árvore Git: sete JPEGs listados e nenhum MP4 publicado; P04 conferido para o estado atual.

## Pendências reais

### Mídia e apresentação
- [ ] Gerar cópia MP4 sem qualquer faixa de áudio a partir do original privado.
- [ ] Verificar tecnicamente que o arquivo derivado não contém stream de áudio.
- [ ] Publicar somente o derivado silenciado em `evidencias/videos/`.
- [ ] Atualizar galeria e inventário após conferir o arquivo publicado.

### Validação técnica
- [ ] Obter arquivo Proteus original, caso exista.
- [ ] Executar ensaios físicos e registrar leituras reais de solo e DHT11.
- [ ] Registrar duração e quantidade dos ciclos de irrigação.
- [ ] Confirmar modelos, alimentação, bomba, relé, bornes e conexões.
- [ ] Executar a matriz de testes e anexar evidências.
- [ ] Registrar e aprovar D01–D04 antes de qualquer alteração funcional; concluir D05 com identificação física dos componentes, alimentação, conexões e proteções.

## Revisão estática do firmware

A análise do código identificou:
1. O alarme de tempo máximo permanece travado até reinicialização.
2. A falha DHT11 sinaliza, mas não bloqueia a irrigação.
3. A porcentagem do solo ainda é impressa mesmo quando a leitura é inválida.
4. A calibração 800/350 precisa ser associada a medições reais.
5. A amostragem usa pausas bloqueantes de 10 ms entre amostras.
6. O limite temporal nominal de 30 s é verificado no ciclo de leitura, após as leituras dos sensores; portanto, o desligamento pode ocorrer depois desse marco. No bloco de controle, o timeout é avaliado antes da condição de umidade >=60%; se ambos forem verdadeiros no mesmo ciclo, o alarme de tempo máximo é ativado.
7. O percentual do solo ainda é convertido e impresso mesmo quando a leitura foi classificada como inválida.

O firmware original foi preservado. O script de exportação foi reforçado para gerar arquivo temporário, validar faixa de vídeo, rejeitar áudio, não sobrescrever destinos existentes, exigir extensão MP4, verificar que o hash do original permaneceu inalterado e não copiar legendas, dados, capítulos ou metadados globais. A revisão do script foi estática; o procedimento FFmpeg/FFprobe foi exercitado com um vídeo sintético com áudio: a saída H.264 foi gerada e a verificação confirmou ausência de stream de áudio. Esse teste valida o pipeline de remoção, não processa nem valida o vídeo original da equipe. Não foram declarados testes de compilação, bancada ou Proteus nesta atualização.

## Integridade das evidências

- Sete fotos estão publicadas e referenciadas na galeria.
- O MP4 original foi removido da branch pública para evitar exposição de vozes de terceiros.
- A versão sem áudio não está publicada.
- A equipe informou que o protótipo funcionou perfeitamente; trata-se de relato, não de validação independente.
- O esquema disponível é lógico, não um diagrama elétrico validado.
- Fotos não permitem confirmar com segurança tensões, bornes, modelos e todas as conexões.

## Plano operacional de fechamento

Foi publicado o [plano operacional de fechamento das pendências](fechamento-operacional-pendencias.md), com evidências exigidas para vídeo, execução dos scripts, decisões D01–D05, validação técnica e critérios de encerramento. Ele não transforma dependências externas em itens concluídos.

## Checklist de aceite e release

O [checklist de entrega](checklist-entrega.md) separa critérios de apresentação pública, validação técnica, segurança e release 1.0.0. Não criar tag nem declarar validação enquanto os gates correspondentes estiverem pendentes.

## Critério para considerar a entrega concluída

A apresentação pública só estará concluída quando o vídeo silenciado estiver publicado e conferido. A validação técnica só poderá ser encerrada com dados reais de ensaio, identificação elétrica e decisões aprovadas pela equipe. Não marcar itens como concluídos sem evidência verificável.


### Correção do publicador de mídias — 13/12/2026

A revisão posterior identificou que o arquivo publicado anteriormente continha blocos duplicados/truncados. O script foi substituído integralmente em `scripts/publicar-midias.ps1`, com uma única implementação coerente. A nova versão limita quantidade e tamanho descompactado do ZIP, rejeita colisões de caminhos, traversal, links simbólicos e extensões não permitidas, verifica assinatura JPEG, exige FFprobe e ausência de áudio para MP4, compara SHA-256 após cópia e remove arquivos criados se a etapa pré-commit falhar. **Ainda não foi executada em PowerShell real**; essa validação permanece pendente.

Foi identificada uma corrupção estrutural no arquivo `scripts/publicar-midias.ps1`: um trecho de filtro MP4 estava truncado e parte do fluxo de publicação aparecia duplicada. O script foi reescrito integralmente, com filtros de extensão corrigidos, rejeição de nomes duplicados, validação FFprobe de vídeo e ausência de áudio, proteção contra sobrescrita por hash, verificação de branch/remoto/árvore de trabalho e atualização controlada da galeria. A inspeção textual confirmou a remoção do trecho corrompido e a existência de um único bloco `finally`. **A execução real do script PowerShell continua pendente**, pois o ambiente atual não disponibiliza PowerShell; não declarar publicação de mídias validada até executar em clone limpo.
