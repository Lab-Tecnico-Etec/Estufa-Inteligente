# Estado atual do projeto

**Atualizado em:** 12/12/2026  
**Repositório:** [Lab-Tecnico-Etec/Estufa-Inteligente](https://github.com/Lab-Tecnico-Etec/Estufa-Inteligente)  
**Branch principal:** `main`

## Resumo

O repositório está público e contém o firmware Arduino, documentação-base de hardware, esquema lógico SVG, inventário de mídias, relatório de validação e revisão estática do firmware. A equipe informou que o protótipo funcionou perfeitamente; essa informação está registrada como relato, sem ser apresentada como certificação ou medição independente.

## Entregas já publicadas

- [x] Repositório público dedicado ao projeto.
- [x] README com visão geral, pinagem, funcionamento programado, segurança e links de documentação.
- [x] Firmware original em `firmware/estufa_inteligente.ino`.
- [x] Mapeamento de hardware derivado do firmware.
- [x] Diagrama lógico SVG, identificado como preliminar.
- [x] Inventário das sete fotos e do vídeo original.
- [x] Sete fotografias JPEG organizadas em `evidencias/fotos/`.
- [x] Vídeo MP4 original organizado em `evidencias/videos/`.
- [x] Relatório de validação com distinção entre relato da equipe e dados medidos.
- [x] Revisão estática do firmware com pontos de atenção e matriz de testes.
- [x] Issue de acompanhamento para concluir evidências e documentação.
- [x] Registro formal das decisões técnicas pendentes criado em `docs/decisoes-tecnicas-pendentes.md`.

## Pendências de publicação e validação

- [x] Preservar o vídeo original com áudio; só criar derivado sem áudio se a avaliação confirmar que o som prejudica a apresentação.
- [ ] Obter e publicar o arquivo Proteus, caso exista e seja disponibilizado.
- [ ] Registrar leituras reais do sensor de solo e do DHT11.
- [ ] Registrar duração e quantidade dos ciclos de irrigação.
- [ ] Confirmar alimentação, modelos dos módulos, bomba, bornes e conexões físicas.
- [ ] Executar testes em bancada e registrar resultados por cenário.
- [ ] Decidir a política de recuperação do alarme de tempo máximo e o tratamento da falha DHT11.

## Revisão estática: decisões pendentes

As escolhas necessárias foram organizadas em um [registro de decisões técnicas](decisoes-tecnicas-pendentes.md), sem alterar o firmware original.

A revisão do código identificou:
1. O alarme de tempo máximo permanece travado até reinicialização, pois não há limpeza de `alarmeBomba`.
2. A falha DHT11 sinaliza, mas não bloqueia a irrigação.
3. A porcentagem do solo ainda é impressa mesmo quando a leitura foi classificada como inválida.
4. Os valores de calibração 800/350 precisam ser associados a medições na montagem real.

Esses pontos foram documentados sem alterar o comportamento do firmware. A equipe deve decidir as políticas antes de qualquer correção funcional.

## Equipe

A composição nominal publicada no README foi conferida no cadastro institucional `Lab-Tecnico-Etec/lab-central/equipe/README.md`. A lista representa a equipe informada pela organização; não foram atribuídas funções individuais sem confirmação.

## Limites e integridade das evidências

- O relato de funcionamento é uma declaração da equipe.
- O esquema atual é lógico e não deve ser usado como diagrama elétrico de montagem.
- Fotos não permitem confirmar com segurança todos os fios, modelos, tensões ou bornes.
- Não foram inventados resultados experimentais.
- A publicação dos binários foi confirmada na árvore da branch `main`, commit `f95f3d32c29dc8ff33bce176dde16afa9fb6e336`: 7 JPEGs em `evidencias/fotos/` e 1 MP4 original em `evidencias/videos/`. A galeria do README referencia as sete fotos e o vídeo.
- O firmware foi preservado sem alterações funcionais nesta etapa.

## Próximo marco

O pacote público de apresentação está organizado: sete fotos e vídeo original removido da branch pública por privacidades, galeria do README e inventário corrigido. O próximo marco técnico é obter dados reais de ensaio, confirmar a montagem elétrica e decidir as políticas de falha antes de alterar o firmware. Como o vídeo contém áudio de outras pessoas, o MP4 original foi removido da branch pública. A equipe deve manter sua cópia em armazenamento privado; a versão destinada à apresentação pública deverá ser silenciada antes de ser publicada. Até que isso seja feito, o projeto deve ser apresentado como **protótipo funcional conforme relato da equipe, com documentação técnica em consolidação**.
