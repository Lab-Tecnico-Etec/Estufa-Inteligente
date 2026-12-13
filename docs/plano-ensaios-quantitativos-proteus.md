# Plano de ensaios quantitativos e simulação Proteus

**Estado:** protocolo preparado; ensaios físicos e simulação ainda não executados.  
**Firmware de referência:** `firmware/estufa_inteligente.ino`.

> Este documento separa os valores configurados no firmware dos resultados que precisam ser medidos. Nenhuma leitura abaixo é apresentada como resultado real.

## 1. Parâmetros de referência do firmware

| Parâmetro | Valor configurado |
|---|---:|
| Sensor de solo | A0 |
| DHT11 | D2 |
| Relé | D7, acionamento em LOW |
| Saída reservada para buzzer (não confirmado fisicamente) | D4 |
| LED verde / vermelho | D5 / D6 |
| Referência de solo seco | 800 |
| Referência de solo úmido | 350 |
| Início da irrigação | umidade calculada <= 30% |
| Fim por umidade | umidade calculada >= 60% |
| Intervalo entre ciclos de leitura | 2.000 ms |
| Amostragem do solo | 10 leituras, intervalo de 10 ms |
| Tempo máximo da bomba | 30.000 ms |
| Bloqueio após desligamento | 60.000 ms |
| Faixa de falha do sensor de solo | leitura média <= 5 ou >= 1018 |

A porcentagem é calculada por interpolação entre 800 (seco) e 350 (úmido), limitada entre 0 e 100%.

### Limiares ADC derivados da função `map()` do Arduino

Como o firmware usa divisão inteira em `map()` e depois `constrain()`, os pontos efetivos de transição não são simplesmente 30% e 60% contínuos:

| Condição no código | Faixa ADC média que a alcança | Observação |
|---|---:|---|
| Umidade calculada <= 30% | 661 a 1017 (leituras válidas) | Pode iniciar irrigação se não houver falha nem bloqueio. |
| Umidade calculada >= 60% | 6 a 530 (leituras válidas) | Pode desligar a irrigação se o motor estiver ligado e a leitura for válida. |
| Faixa intermediária | 531 a 660 | Mantém o estado anterior da bomba (histerese). |

Essas faixas são cálculo estático a partir dos parâmetros e da aritmética inteira do firmware; não são medições do sensor físico. Valores inválidos (<=5 ou >=1018) continuam sendo tratados pela lógica de falha antes da decisão da bomba.

### Precisão temporal do limite de 30 segundos

O firmware verifica o tempo máximo dentro do ciclo periódico de leitura (2.000 ms), após a amostragem do solo e a leitura do DHT11. Portanto, 30.000 ms é o limite nominal configurado, não uma garantia de desligamento exatamente nesse instante. O ensaio T08 deve medir o tempo real entre o acionamento e o desligamento do relé e registrar a maior duração observada em repetições.

## 2. Instrumentos e preparação necessários

- Protótipo montado com Arduino UNO, sensor de solo, DHT11, módulo de relé e bomba (ou carga de teste segura).
- Computador com monitor serial configurado para 9600 baud.
- Multímetro para verificar alimentação e estado elétrico do relé.
- Recipientes/condições de solo identificados para repetir as medições.
- Cronômetro ou registro temporal para duração dos ciclos.
- Identificação da alimentação, tensão e corrente nominais de cada módulo antes de energizar.
- Supervisão da equipe e proteção contra água em contato com a eletrônica.

**Segurança:** não ligar a bomba nem qualquer carga de potência sem confirmar tensão, corrente, isolamento, capacidade dos contatos do relé e fonte apropriada. Não conectar a bomba diretamente a pinos do Arduino.

## 3. Matriz de ensaios físicos

Preencher os campos de resultado somente após executar cada ensaio. Repetir cada condição pelo menos 5 vezes para observar consistência.

| ID | Condição / procedimento | Resultado esperado pelo firmware | Medição a registrar | Estado |
|---|---|---|---|---|
| T01 | Ligar o sistema e aguardar inicialização | Mensagem de inicialização; relé em OFF | Tensão de alimentação; estado do relé; horário | Não executado |
| T02 | Aplicar condição seca e registrar A0 | Iniciar irrigação quando cálculo <= 30% | 10 leituras, média, %, tempo até acionamento | Não executado |
| T03 | Aplicar condição úmida e registrar A0 | Desligar bomba quando cálculo >= 60% | Média A0, %, tempo de desligamento | Não executado |
| T04 | Manter condição entre 30% e 60% | Manter estado anterior (histerese) | Média A0, %, estado do relé | Não executado |
| T05 | Simular leitura de solo <= 5 | Declarar falha e desligar bomba se ativa | Média A0, estado do relé, sinalização | Não executado |
| T06 | Simular leitura de solo >= 1018 | Declarar falha e desligar bomba se ativa | Média A0, estado do relé, sinalização | Não executado |
| T07 | Provocar falha/desconexão do DHT11 | Sinalizar por LEDs/Serial e omitir dados ambientais | Mensagens seriais e LEDs (buzzer desativado) | Não executado |
| T08 | Manter irrigação sem atingir 60% | Desligar ao atingir 30.000 ms e alarmar | Duração real do acionamento | Não executado |
| T09 | Após desligamento, manter solo seco | Não reiniciar antes de 60.000 ms | Tempo entre desligamento e novo acionamento | Não executado |
| T10 | Normalizar sensor após falha | Exibir recuperação e limpar falha de solo | Leitura e tempo de recuperação | Não executado |
| T11 | Observar LEDs em espera, irrigação e falha | Verde em espera; vermelho em irrigação/falha | Estado e tensão nos pinos | Não executado |
| T12 | Confirmar estado da saída D4 | Deve permanecer em LOW/noTone no firmware público atual; presença do buzzer físico não está confirmada | Confirmar nível LOW/noTone e registrar se o hardware está conectado | Não executado |
| T13 | Durante irrigação, atingir simultaneamente limiar úmido e limite temporal | O timeout é avaliado primeiro; deve ativar `alarmeBomba` e desligar a bomba por tempo máximo | Registrar umidade calculada, tempo decorrido, mensagem Serial e estado de `alarmeBomba` | Não executado |
| T14 | Recuperar DHT11 após uma leitura NaN | Exibir mensagem de normalização e voltar a mostrar dados ambientais válidos | Registrar sequência de falha/recuperação e valores do DHT11 | Não executado |

## 4. Folha de registro quantitativo

Copiar uma linha por repetição. Não preencher por estimativa.

| Ensaio | Repetição | Leitura média A0 | Umidade calculada (%) | Temperatura (°C) | Umidade do ar (%) | Relé (ON/OFF) | Duração (s) | Observações |
|---|---:|---:|---:|---:|---:|---|---:|---|
|  | 1 |  |  |  |  |  |  |  |
|  | 2 |  |  |  |  |  |  |  |
|  | 3 |  |  |  |  |  |  |  |
|  | 4 |  |  |  |  |  |  |  |
|  | 5 |  |  |  |  |  |  |  |

### Critérios de avaliação

- Registrar média, mínimo, máximo e dispersão das leituras do sensor de solo em cada condição.
- Comparar o ponto real de acionamento/desligamento com os limiares configurados, sem alterar os dados para fazê-los coincidir.
- Confirmar que o relé permanece desenergizado na inicialização e durante falha do sensor de solo.
- Confirmar o limite de 30 s e o bloqueio de 60 s com medição temporal.
- Documentar qualquer divergência, repetição inválida ou comportamento inesperado.
- Não declarar precisão agronômica: o percentual é uma escala calibrada do protótipo, não uma medição laboratorial de teor volumétrico de água.

## 5. Roteiro de simulação no Proteus

Não foi localizado nem fornecido um arquivo de projeto Proteus (`.pdsprj`) nesta entrega. Portanto, não existe simulação executada ou resultado de Proteus a declarar.

Para montar uma simulação reproduzível:

1. Criar projeto com Arduino UNO/ATmega328P e associar o firmware compilado.
2. Representar o sensor de solo por uma fonte analógica ajustável ligada a A0. Testar valores representativos de 800, 350 e os limites de falha 5/1018.
3. Representar o DHT11 apenas se o modelo/simulador disponível suportar o componente e a biblioteca utilizada. Caso contrário, registrar explicitamente a limitação; não substituir silenciosamente por um sensor diferente.
4. Representar o relé em D7 com lógica ativa em LOW e uma carga indicadora de baixa tensão. Não simular conexão de rede elétrica.
5. Representar LEDs em D5/D6. O buzzer em D4 deve permanecer sem acionamento conforme o firmware atual.
6. Executar os cenários T01–T14 que forem suportados pelo modelo.
7. Salvar o projeto Proteus, versão do software, modelos utilizados, arquivo HEX/firmware, capturas de tela e logs em `docs/proteus/` ou `evidencias/proteus/`.
8. Comparar a saída simulada com o comportamento esperado, anotando os cenários não suportados.

## 6. Limitações e pontos de atenção identificados no código

- A falha do DHT11 gera alerta, mas não bloqueia a irrigação.
- O alarme de tempo máximo permanece ativo até reinicialização; não há rotina de reconhecimento/limpeza.
- A porcentagem do solo continua sendo calculada e impressa mesmo quando a leitura foi classificada como falha.
- A rotina `lerSolo()` usa `delay(10)` entre amostras; os ciclos não são totalmente não bloqueantes.
- O esquema publicado é lógico e ainda não substitui diagrama elétrico validado com modelos, tensões, correntes e alimentação.

## 7. Conclusão atual

O protocolo está pronto para execução e documentação dos resultados. **Nenhum ensaio físico, medição quantitativa ou teste Proteus é declarado como concluído neste momento**, pois isso exige acesso ao protótipo, instrumentos e/ou ao arquivo de projeto original. Após a execução, anexar dados brutos, fotos, logs e arquivos de simulação antes de atualizar o estado para concluído.
