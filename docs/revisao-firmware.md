# Revisão estática do firmware

**Data da revisão inicial:** 12/12/2026  
**Atualização documental:** 12/12/2026  
**Arquivo revisado:** `firmware/estufa_inteligente.ino`  
**Escopo:** leitura do código-fonte publicado. Não houve compilação nem ensaio físico nesta revisão.

## Resultado executivo

O firmware apresenta uma estrutura compreensível para um protótipo educacional: leitura média do sensor de solo, leitura do DHT11, histerese de irrigação, limite de tempo da bomba, intervalo mínimo entre acionamentos e sinalização por LEDs/Serial. A saída D4 reservada para buzzer está explicitamente silenciada; a presença do componente físico não foi confirmada.

Foram identificados pontos que precisam ser decididos/documentados antes de considerar o comportamento fechado para uma demonstração pública ou reprodução por terceiros. Nenhum deles foi corrigido nesta revisão para preservar o firmware original informado pela equipe.

## Achados

### 1. Alarme de tempo máximo fica travado até reinicialização

**Evidência no código:** quando a bomba ultrapassa `TEMPO_MAXIMO_BOMBA`, `alarmeBomba` recebe `true`. Não há atribuição posterior de `false` em nenhuma rotina.

**Efeito:** a condição `!alarmeBomba` impede novos acionamentos da bomba até que o Arduino seja reiniciado. Isso pode ser intencional como bloqueio de segurança, mas precisa ser explicitado ao operador.

**Decisão necessária:** manter bloqueio permanente até reset (com procedimento de recuperação documentado) ou implementar recuperação controlada após inspeção. Não remover a proteção sem avaliação.

### 2. Falha do DHT11 sinaliza, mas não bloqueia a irrigação

**Evidência no código:** `falhaDHT` ativa os LEDs e altera a mensagem de estado (o buzzer está silenciado no firmware atual), porém a condição de acionamento da bomba verifica `!falhaSolo` e `!alarmeBomba`, não verifica `!falhaDHT`.

**Efeito:** a irrigação automática pode continuar mesmo sem temperatura/umidade do ar disponíveis.

**Decisão necessária:** confirmar se o DHT11 é apenas telemetria ambiental ou se sua falha deve impedir a irrigação. Documentar a decisão de segurança.

### 3. Sensor de solo inválido: conversão ainda é exibida

**Evidência no código:** a conversão para porcentagem é calculada mesmo quando `falhaSolo` está ativa.

**Efeito:** a porcentagem impressa no Serial pode parecer válida apesar da leitura ter sido classificada como falha. O controle da bomba é bloqueado pela condição `!falhaSolo`, mas a apresentação pode confundir o operador.

**Melhoria recomendada:** exibir explicitamente “indisponível” quando `falhaSolo` estiver ativa, sem usar a porcentagem calculada como medição válida.

### 4. Calibração é fixa no firmware

Os pontos 800 (seco) e 350 (úmido) são constantes no código. A porcentagem resultante depende do sensor, solo, alimentação e montagem utilizados.

**Ação necessária:** registrar como esses valores foram obtidos e em quais condições. Não tratar os percentuais como uma medição universal sem calibração física.

### 5. A rotina de amostragem contém pausas bloqueantes

**Evidência no código:** `lerSolo()` executa dez chamadas a `analogRead()` e aplica `delay(10)` entre elas.

**Efeito:** a coleta ocupa aproximadamente 100 ms por ciclo, além do tempo das próprias leituras. Durante esse trecho, o `loop()` não executa outras tarefas. O loop também fica temporariamente ocupado durante a amostragem; o buzzer permanece silenciado pelo firmware.

**Decisão necessária:** para o protótipo atual, confirmar se essa latência é aceitável. Uma futura implementação não bloqueante deve ser tratada como melhoria separada e testada para não alterar os tempos de controle.

### 6. Alimentação e estágio de potência não estão definidos pelo firmware

O código controla um módulo relé pelo pino D7, ativo em LOW. Ele não informa tensão/corrente da bomba, fonte externa, bornes do relé, isolamento ou proteção elétrica.

**Ação necessária:** validar o circuito físico e registrar modelo e especificações dos componentes antes de publicar um esquema elétrico de montagem.

## Comportamento por condição — leitura estática

A tabela resume a prioridade efetiva das condições no bloco de controle da bomba. Ela descreve o código atual, não uma recomendação de segurança para instalação real.

| Condição observada no ciclo | Ação sobre a bomba | Estado/sinalização |
|---|---|---|
| Leitura média do solo <= 5 ou >= 1018 | Desliga se estiver ligada; não inicia | Falha de solo; LED vermelho; mensagem Serial |
| Bomba ligada e tempo decorrido >= 30.000 ms | Desliga e ativa bloqueio latched | LED vermelho; alarme permanece até reset |
| Solo válido e bomba ligada, umidade calculada >= 60% | Desliga | LED verde se não houver outra falha |
| Bomba desligada, solo válido e umidade calculada <= 30%, sem alarme | Liga se o intervalo de 60.000 ms permitir | LED vermelho |
| Solo entre os limiares, sem condição de desligamento | Mantém o estado atual | Estado indicado pelos LEDs |
| Falha do DHT11 | Não altera diretamente a decisão da bomba | LED vermelho e mensagem Serial; dados ambientais omitidos |
| Saída D4 reservada para buzzer | Não emite sinal sonoro no firmware | Mantida em LOW e `noTone()`; componente físico não confirmado |

**Prioridade importante:** o timeout é testado primeiro no encadeamento `if / else if`. Se a bomba está ligada e, no mesmo ciclo, tanto o tempo >= 30.000 ms quanto o solo >= 60% forem verdadeiros, o firmware ativa `alarmeBomba` e desliga a bomba pelo timeout. O desligamento por umidade só é avaliado quando a condição de timeout é falsa.

**Recuperação:** falha de solo é limpa quando a leitura volta à faixa válida. Falha DHT é limpa quando ambas as leituras deixam de ser NaN. O alarme de tempo máximo, diferentemente dessas falhas, não possui recuperação automática.

## Matriz de testes e rastreabilidade

A matriz operacional vigente está centralizada em [plano-ensaios-quantitativos-proteus.md](plano-ensaios-quantitativos-proteus.md) e contém T01–T14. Para evitar duas listas divergentes, esta revisão não mantém uma segunda numeração de testes.

Os cenários cobertos são: inicialização e estado seguro do relé (T01), acionamento por solo seco (T02), desligamento por solo úmido (T03), histerese (T04), falhas nos extremos do ADC (T05–T06), falha e recuperação do DHT11 (T07 e T14), timeout da bomba (T08), intervalo de segurança (T09), recuperação do sensor de solo (T10), LEDs (T11), buzzer silenciado (T12) e prioridade entre limiar úmido e timeout (T13).

Todos permanecem **não executados** até que haja registro de bancada/simulação com data, responsável, montagem, condição inicial, valores observados, resultado, evidência e observações. A descrição do comportamento esperado não equivale a aprovação do ensaio.

## Plano de fechamento

1. A equipe decide formalmente a política de bloqueio do alarme de bomba.
2. A equipe decide se falha DHT11 deve bloquear ou apenas sinalizar.
3. Corrigir a indicação serial de leitura de solo inválida, se aprovado.
4. Calibrar o sensor na montagem real e registrar dados.
5. Confirmar a parte elétrica e atualizar o diagrama a partir da montagem.
6. Avaliar se a amostragem bloqueante é aceitável para a demonstração.
7. Executar a matriz de testes e anexar resultados reais.
8. Somente então avaliar uma versão revisada do firmware.

## Verificações adicionais do fluxo de controle

- **Prioridade da parada:** o timeout é avaliado antes da condição de solo úmido. Se ambos os critérios forem verdadeiros no mesmo ciclo, o firmware ativa o alarme de tempo máximo e desliga a bomba por timeout.
- **Atualização do timeout:** a verificação ocorre somente após o intervalo de leitura, a média das amostras do solo e as leituras do DHT11. O tempo nominal de 30.000 ms não constitui corte temporal rígido nem proteção elétrica independente.
- **Indicação dos LEDs:** a saída vermelha é ativada quando a bomba está ligada ou qualquer uma das flags de falha/alarme está ativa. Assim, a cor vermelha não identifica isoladamente qual condição ocorreu; a mensagem Serial é necessária para distinguir o estado.
- **Mensagem de estado Serial:** a ordem de prioridade exibida é falha de solo, falha DHT, alarme da bomba, irrigação e espera. Se houver mais de uma condição simultânea, somente a primeira correspondente será impressa como estado principal.
- **Inicialização do relé:** o nível OFF é escrito antes de configurar o pino como saída; em placas AVR, o latch de saída é então mantido ao mudar o modo do pino. Isso é uma observação do código, não substitui verificação elétrica do módulo e do comportamento durante energização/reset.

## Limitações

Esta é uma revisão estática do código recebido. Não foram executados compilador Arduino, simulador Proteus ou testes de bancada nesta etapa. Não é certificação, laudo de segurança nem prova independente de funcionamento.
