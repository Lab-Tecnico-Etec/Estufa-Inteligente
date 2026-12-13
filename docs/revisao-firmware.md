# Revisão estática do firmware

**Data da revisão inicial:** 12/12/2026  
**Atualização documental:** 13/12/2026  
**Arquivo revisado:** `firmware/estufa_inteligente.ino`  
**Escopo:** leitura do código-fonte publicado. Não houve compilação nem ensaio físico nesta revisão.

## Resultado executivo

O firmware apresenta uma estrutura compreensível para um protótipo educacional: leitura média do sensor de solo, leitura do DHT11, histerese de irrigação, limite de tempo da bomba, intervalo mínimo entre acionamentos e sinalização por LEDs/Serial. O buzzer está explicitamente silenciado.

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

### 6. A rotina de amostragem contém pausas bloqueantes

**Evidência no código:** `lerSolo()` executa dez chamadas a `analogRead()` e aplica `delay(10)` entre elas.

**Efeito:** a coleta ocupa aproximadamente 100 ms por ciclo, além do tempo das próprias leituras. Durante esse trecho, o `loop()` não executa outras tarefas. O controle da sirene também fica temporariamente sem atualização durante a amostragem.

**Decisão necessária:** para o protótipo atual, confirmar se essa latência é aceitável. Uma futura implementação não bloqueante deve ser tratada como melhoria separada e testada para não alterar os tempos de controle.

### 5. Alimentação e estágio de potência não estão definidos pelo firmware

O código controla um módulo relé pelo pino D7, ativo em LOW. Ele não informa tensão/corrente da bomba, fonte externa, bornes do relé, isolamento ou proteção elétrica.

**Ação necessária:** validar o circuito físico e registrar modelo e especificações dos componentes antes de publicar um esquema elétrico de montagem.

## Comportamento por condição — leitura estática

A tabela resume a prioridade efetiva das condições no bloco de controle da bomba. Ela descreve o código atual, não uma recomendação de segurança para instalação real.

| Condição observada no ciclo | Ação sobre a bomba | Estado/sinalização |
|---|---|---|
| Leitura média do solo <= 5 ou >= 1018 | Desliga se estiver ligada; não inicia | Falha de solo; LED vermelho; mensagem Serial |
| Solo válido e bomba ligada, umidade calculada >= 60% | Desliga | LED verde se não houver outra falha |
| Bomba ligada e tempo decorrido >= 30.000 ms | Desliga e ativa bloqueio latched | LED vermelho; alarme permanece até reset |
| Bomba desligada, solo válido e umidade calculada <= 30%, sem alarme | Liga se o intervalo de 60.000 ms permitir | LED vermelho |
| Solo entre os limiares, sem condição de desligamento | Mantém o estado atual | Estado indicado pelos LEDs |
| Falha do DHT11 | Não altera diretamente a decisão da bomba | LED vermelho e mensagem Serial; dados ambientais omitidos |
| Buzzer | Não emite sinal sonoro | Mantido em LOW e `noTone()` |

**Prioridade importante:** se a bomba está ligada e, no mesmo ciclo, o solo atinge o limiar úmido, o bloco de desligamento por umidade tem prioridade sobre o limite máximo de tempo, pois é testado primeiro no encadeamento `if / else if`. Nesse caso, o alarme de tempo máximo não é ativado naquele ciclo.

**Recuperação:** falha de solo é limpa quando a leitura volta à faixa válida. Falha DHT é limpa quando ambas as leituras deixam de ser NaN. O alarme de tempo máximo, diferentemente dessas falhas, não possui recuperação automática.

## Matriz de testes recomendada

| ID | Cenário | Resultado esperado a verificar |
|---|---|---|
| T01 | Solo abaixo/igual a 30% | Inicia irrigação se não houver falha nem bloqueio |
| T02 | Solo entre 31% e 59% | Mantém o estado atual; não deve oscilar por limiar único |
| T03 | Solo igual/acima de 60% durante irrigação | Desliga a bomba |
| T04 | Bomba atinge 30 s | Desliga e ativa alarme/bloqueio |
| T05 | Reinício após alarme de tempo máximo | Confirmar se o reset libera a operação |
| T06 | Leitura do solo <= 5 ou >= 1018 | Desliga bomba e sinaliza falha |
| T07 | DHT11 retorna NaN | Sinaliza falha; confirmar se irrigação deve continuar |
| T08 | Após desligamento, antes de 60 s | Não permite novo acionamento |
| T09 | Após completar 60 s de intervalo | Permite novo acionamento se solo estiver seco e sem bloqueios |
| T10 | Recuperação de falha de sensor | Mensagem e sinalização retornam ao estado normal |

Registrar para cada teste: data, responsável, montagem, condição inicial, valores observados, resultado (passou/falhou), evidência e observações.

## Plano de fechamento

1. A equipe decide formalmente a política de bloqueio do alarme de bomba.
2. A equipe decide se falha DHT11 deve bloquear ou apenas sinalizar.
3. Corrigir a indicação serial de leitura de solo inválida, se aprovado.
4. Calibrar o sensor na montagem real e registrar dados.
5. Confirmar a parte elétrica e atualizar o diagrama a partir da montagem.
6. Avaliar se a amostragem bloqueante é aceitável para a demonstração.
7. Executar a matriz de testes e anexar resultados reais.
8. Somente então avaliar uma versão revisada do firmware.

## Limitações

Esta é uma revisão estática do código recebido. Não foram executados compilador Arduino, simulador Proteus ou testes de bancada nesta etapa. Não é certificação, laudo de segurança nem prova independente de funcionamento.
