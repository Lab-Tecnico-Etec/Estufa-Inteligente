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
- [x] Relatório de validação com distinção entre relato da equipe e dados medidos.
- [x] Revisão estática do firmware com pontos de atenção e matriz de testes.
- [x] Issue de acompanhamento para concluir evidências e documentação.

## Pendências de publicação e validação

- [ ] Publicar as sete fotografias JPEG originais.
- [ ] Publicar o MP4 original.
- [ ] Publicar a cópia MP4 sem áudio.
- [ ] Atualizar o inventário com links dos arquivos efetivamente publicados.
- [ ] Obter a relação nominal dos membros da organização e confirmar quem participou diretamente do projeto.
- [ ] Obter e publicar o arquivo Proteus, caso exista e seja disponibilizado.
- [ ] Registrar leituras reais do sensor de solo e do DHT11.
- [ ] Registrar duração e quantidade dos ciclos de irrigação.
- [ ] Confirmar alimentação, modelos dos módulos, bomba, bornes e conexões físicas.
- [ ] Executar testes em bancada e registrar resultados por cenário.
- [ ] Decidir a política de recuperação do alarme de tempo máximo e o tratamento da falha DHT11.

## Revisão estática: decisões pendentes

A revisão do código identificou:
1. O alarme de tempo máximo permanece travado até reinicialização, pois não há limpeza de `alarmeBomba`.
2. A falha DHT11 sinaliza, mas não bloqueia a irrigação.
3. A porcentagem do solo ainda é impressa mesmo quando a leitura foi classificada como inválida.
4. Os valores de calibração 800/350 precisam ser associados a medições na montagem real.

Esses pontos foram documentados sem alterar o comportamento do firmware. A equipe deve decidir as políticas antes de qualquer correção funcional.

## Equipe

A página pública [Lab-Tecnico-Etec — People](https://github.com/orgs/Lab-Tecnico-Etec/people) informa que a organização não possui membros públicos visíveis. Isso não prova que não existam membros: a associação pode estar configurada como privada. A integração disponível não tem permissão para consultar a lista completa de membros privados. Um proprietário da organização pode exportar o relatório de membros em CSV/JSON pela interface GitHub e disponibilizar apenas os nomes/usuários que deseja publicar. Não usar autores de commits como substitutos da lista oficial de membros.

## Limites e integridade das evidências

- O relato de funcionamento é uma declaração da equipe.
- O esquema atual é lógico e não deve ser usado como diagrama elétrico de montagem.
- Fotos não permitem confirmar com segurança todos os fios, modelos, tensões ou bornes.
- Não foram inventados resultados experimentais.
- A preparação local de mídias não equivale à publicação dos binários no GitHub.
- O firmware foi preservado sem alterações funcionais nesta etapa.

## Próximo marco

O próximo marco é concluir a publicação das evidências originais e obter dados suficientes para validar o circuito e o comportamento do firmware. Até que isso seja feito, o projeto deve ser apresentado como **protótipo funcional conforme relato da equipe, com documentação técnica em consolidação**.
