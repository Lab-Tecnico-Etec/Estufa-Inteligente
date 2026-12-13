# Esquema-base do hardware

Diagrama visual: [abrir esquema lógico em SVG](esquema-logico-hardware.svg).

> **Status:** esquema lógico preliminar derivado exclusivamente dos pinos e periféricos declarados no firmware. Ainda não é um diagrama elétrico validado da montagem física.

## 1. Mapeamento de sinais do Arduino UNO

| Elemento identificado no firmware | Pino Arduino UNO | Tipo de sinal | Observação |
|---|---:|---|---|
| Sensor de umidade do solo | A0 | Entrada analógica | O firmware faz 10 leituras e calcula a média. |
| DHT11 | D2 | Dados digitais | Biblioteca `DHT.h`; tipo configurado como DHT11. |
| Buzzer/sirene | D4 | Saída digital | O pino está reservado no firmware; a presença e o tipo do componente físico precisam ser confirmados. O firmware público atual mantém a saída silenciada (`noTone()` e nível LOW). |
| LED verde | D5 | Saída digital | Ligado no estado de espera sem falhas. |
| LED vermelho | D6 | Saída digital | Ligado durante irrigação ou em condição de falha/alarme. |
| Módulo relé | D7 | Saída digital | Acionamento ativo em nível LOW; desligado em HIGH. |
| Comunicação serial | USB/Serial | Comunicação | 9.600 baud. |

## 2. Diagrama funcional de sinais

```mermaid
flowchart LR
  UNO[Arduino UNO]
  SOLO[Sensor de umidade do solo]
  DHT[DHT11]
  D4[D4 reservado — saída silenciada; componente físico não confirmado]
  VG[LED verde]
  VR[LED vermelho]
  RELE[Módulo relé]
  BOMBA[Bomba / motor de irrigação]

  SOLO -->|Sinal analógico A0| UNO
  DHT -->|Dados D2| UNO
  UNO -->|D4 reservado| D4
  UNO -->|D5| VG
  UNO -->|D6| VR
  UNO -->|D7 ativo em LOW| RELE
  RELE -.->|Comutação da carga: ligação física a confirmar| BOMBA
```

A linha tracejada entre relé e bomba representa apenas a função indicada pelo firmware (acionar/desacionar o motor). Não define os bornes, a tensão, a corrente ou a fonte da bomba.

## 3. Esquema de ligação lógica

- **Sensor de solo:** saída analógica do módulo/sensor deve chegar a A0. Alimentação e GND precisam ser confirmados na montagem.
- **DHT11:** linha de dados no pino D2. Alimentação, GND e eventual resistor de pull-up dependem do módulo/versão do sensor utilizado e precisam ser conferidos.
- **Buzzer:** reservado no pino D4, mas sem sinal sonoro no firmware público atual. A presença física, o tipo (ativo/passivo) e a necessidade de driver precisam ser confirmados antes de qualquer reativação.
- **LED verde:** controle no D5.
- **LED vermelho:** controle no D6.
- **Relé:** entrada de controle no D7. A lógica do código é ativa em LOW. Alimentação do módulo e contatos COM/NO/NC não estão especificados no código.

## 4. Lógica de acionamento documentada no código

- Leitura periódica: 2.000 ms.
- Sensor de solo: média de 10 amostras, com intervalo de 10 ms entre amostras.
- Conversão calibrada: leitura 800 representa 0% (seco) e 350 representa 100% (úmido), limitada entre 0 e 100%.
- Início da irrigação: umidade calculada menor ou igual a 30%.
- Fim por umidade: umidade calculada maior ou igual a 60%.
- Limite nominal de acionamento da bomba: 30.000 ms; a verificação ocorre no ciclo de leitura após as leituras dos sensores, não sendo um corte temporal rígido.
- Intervalo de segurança após desligamento: 60.000 ms.
- Falha do sensor de solo: leitura média menor/igual a 5 ou maior/igual a 1.018.
- Falha do DHT11: leitura de temperatura ou umidade inválida (NaN).
- Em falha de solo, a bomba é desligada se estiver ligada. Falha DHT gera sinalização, mas o firmware não bloqueia explicitamente a irrigação por esse motivo.

## 5. O que ainda precisa ser confirmado para fechar o esquema elétrico

1. Modelo exato do sensor de umidade do solo (sensor resistivo ou capacitivo; módulo e pinagem).
2. DHT11 em módulo de três pinos ou sensor de quatro pinos.
3. Modelo e tensão de alimentação do módulo relé.
4. Tipo, tensão, corrente e fonte da bomba/motor.
5. Ligações reais de VCC e GND de cada módulo.
6. Uso dos contatos COM, NO ou NC do relé.
7. Existência de transistor/driver, diodo de proteção, fonte externa ou outros componentes.
8. Valores dos resistores dos LEDs e eventual resistor de pull-up do DHT11.
9. Conferência com o arquivo original do Proteus e fotos nítidas da montagem.

**Segurança:** não ligar uma bomba ou outra carga diretamente a um pino do Arduino. A interface de potência, isolamento, proteção e alimentação deve ser verificada conforme a tensão/corrente reais e o módulo utilizado. Não reproduzir ligações de rede elétrica com base apenas neste esquema lógico.

## 6. Critério de fidelidade

Este documento separa o que está explicitamente declarado no firmware daquilo que ainda depende de inspeção física. Não foram inferidos valores de alimentação, terminais do relé, modelo da bomba nem conexões de energia.
