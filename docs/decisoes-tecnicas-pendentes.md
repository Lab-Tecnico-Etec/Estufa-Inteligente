# Registro de decisões técnicas pendentes

**Estado:** aguardando confirmação da equipe.  
**Regra:** este documento não altera o firmware. As opções precisam ser decididas pelos responsáveis pelo protótipo antes de qualquer mudança funcional.

## D01 — Recuperação após tempo máximo da bomba

**Comportamento atual:** o firmware verifica o limite nominal de 30.000 ms no ciclo de leitura, após a amostragem do solo e a leitura do DHT11. O desligamento pode ocorrer depois desse marco. Quando a condição é detectada, a bomba é desligada e `alarmeBomba` é ativado; o alarme não é limpo durante a execução e um reset é necessário para liberar novo acionamento.

- [ ] A — Manter bloqueio até reinicialização e documentar procedimento de reset.
- [ ] B — Permitir reconhecimento manual após inspeção do sistema.
- [ ] C — Outra política (descrever abaixo).

**Decisão aprovada:** Não definida.  
**Responsável pela aprovação:** Não definido.  
**Data:** Não definida.

## D02 — Falha do DHT11

**Comportamento atual:** falha do DHT11 aciona sinalização visual e serial e omite os dados ambientais. O buzzer está silenciado no firmware público atual. A falha não bloqueia a irrigação automática.

- [ ] A — DHT11 é telemetria; a irrigação continua se o sensor de solo estiver válido (comportamento atual).
- [ ] B — Qualquer falha DHT11 também bloqueia a irrigação.
- [ ] C — Outra política (descrever abaixo).

**Decisão aprovada:** Não definida.  
**Responsável pela aprovação:** Não definido.  
**Data:** Não definida.

## D03 — Apresentação de leitura inválida do solo

**Comportamento atual:** mesmo quando a leitura é classificada como falha (média <= 5 ou >= 1018), o firmware ainda converte e imprime um percentual. A lógica de controle bloqueia a irrigação nessa condição.

- [ ] A — Alterar a saída serial para exibir “INDISPONÍVEL” quando a leitura for inválida.
- [ ] B — Manter a saída atual por compatibilidade com a demonstração.
- [ ] C — Outra apresentação (descrever abaixo).

**Decisão aprovada:** Não definida.  
**Responsável pela aprovação:** Não definido.  
**Data:** Não definida.

## D04 — Calibração 800/350

**Comportamento atual:** os valores são constantes no código, mas não há planilha de leituras brutas que comprove como foram obtidos.

- [ ] A — Manter 800/350 após registrar cinco ou mais leituras por condição e identificar o substrato.
- [ ] B — Recalibrar com a montagem real e substituir os valores apenas após aprovação.
- [ ] C — Outra abordagem (descrever abaixo).

**Decisão aprovada:** Não definida.  
**Responsável pela aprovação:** Não definido.  
**Data:** Não definida.

## D05 — Diagrama elétrico definitivo

Antes de converter o esquema lógico em diagrama de ligação, registrar:
- modelo e tipo do sensor de solo;
- versão/pinagem do DHT11;
- modelo e tensão do módulo relé;
- tensão, corrente e fonte da bomba;
- bornes COM/NO/NC efetivamente usados;
- alimentação e GND de cada módulo;
- drivers, diodos, resistores e proteções existentes.

**Estado:** dados físicos não confirmados. Não inferir ou completar por suposição.

## Histórico de aprovação

| Data | Decisão | Aprovado por | Evidência/ata |
|---|---|---|---|
| — | Nenhuma decisão registrada | — | — |
