<div align="center">

# 🌱 Estufa Inteligente

### Sistema automatizado de monitoramento e irrigação com Arduino UNO

**Projeto educacional · Lab Técnico ETEC · 2026**

[Visão geral](#-sobre-o-projeto) · [Demonstração](#-demonstração-e-galeria) · [Equipe](#-equipe) · [Hardware](#-hardware-e-ligações) · [Funcionamento](#-como-funciona) · [Firmware](#-código-fonte) · [Documentação](#-documentação)

</div>

---

> **Estado do projeto:** protótipo montado e funcionamento relatado como satisfatório pela equipe. A documentação técnica e a relação nominal dos cinco integrantes estão publicadas. As sete fotografias estão publicadas. O vídeo original foi removido da branch pública por conter vozes de terceiros; a versão pública sem áudio ainda está pendente de geração e verificação.

## 🌿 Sobre o projeto

A **Estufa Inteligente** é um protótipo de automação desenvolvido com Arduino UNO para acompanhar condições ambientais e controlar a irrigação de forma automática. O sistema lê a umidade do solo, monitora temperatura e umidade do ar com o DHT11 e aciona uma bomba por meio de um módulo relé conforme limites configurados no firmware.

O objetivo é demonstrar, em uma montagem física, como sensores, lógica embarcada e atuadores podem trabalhar juntos para automatizar uma tarefa de cultivo.

### O que o protótipo reúne

- Monitoramento analógico da umidade do solo.
- Monitoramento de temperatura e umidade do ar.
- Irrigação automática com limiares de acionamento e desligamento distintos.
- Sinalização visual e serial de estados e falhas; o buzzer está desativado no firmware atual.
- Proteção por tempo máximo de acionamento da bomba e intervalo mínimo entre ciclos.

## 📸 Demonstração e galeria

A galeria abaixo reúne as fotografias do protótipo. O vídeo original foi removido da branch pública por conter vozes de terceiros. A versão pública sem áudio ainda será gerada e publicada após verificação.

<!-- GALERIA-ESTUFA-INICIO -->
### Fotografias do protótipo

**WhatsApp Image 2026-12-03 at 18.39.18 (1).jpeg**

![WhatsApp Image 2026-12-03 at 18.39.18 (1).jpeg](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2018.39.18%20%281%29.jpeg)

**WhatsApp Image 2026-12-03 at 18.39.18.jpeg**

![WhatsApp Image 2026-12-03 at 18.39.18.jpeg](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2018.39.18.jpeg)

**WhatsApp Image 2026-12-03 at 18.45.33.jpeg**

![WhatsApp Image 2026-12-03 at 18.45.33.jpeg](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2018.45.33.jpeg)

**WhatsApp Image 2026-12-03 at 21.48.03 (1).jpeg**

![WhatsApp Image 2026-12-03 at 21.48.03 (1).jpeg](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2021.48.03%20%281%29.jpeg)

**WhatsApp Image 2026-12-03 at 21.48.03.jpeg**

![WhatsApp Image 2026-12-03 at 21.48.03.jpeg](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2021.48.03.jpeg)

**WhatsApp Image 2026-12-03 at 21.48.04 (1).jpeg**

![WhatsApp Image 2026-12-03 at 21.48.04 (1).jpeg](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2021.48.04%20%281%29.jpeg)

**WhatsApp Image 2026-12-03 at 21.48.04.jpeg**

![WhatsApp Image 2026-12-03 at 21.48.04.jpeg](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2021.48.04.jpeg)

### Vídeo de demonstração

O vídeo original foi removido do repositório público porque contém vozes de terceiros. A equipe deve manter o original em armazenamento privado. A versão pública sem áudio ainda não foi gerada nem publicada. Consulte o [procedimento seguro de exportação](scripts/gerar-video-sem-audio.ps1) e as [instruções da pasta de vídeos](evidencias/videos/README.md).
<!-- GALERIA-ESTUFA-FIM -->

**Evidências:** [7 fotografias](evidencias/fotos/) · [inventário completo](docs/inventario-midias.md).

## 👥 Equipe

O projeto é desenvolvido pelos integrantes do **Lab Técnico ETEC**. A relação abaixo foi conferida no cadastro institucional da equipe mantido no repositório central da organização.

| Integrante | GitHub |
|---|---|
| **Luca Toniolo** | [@Lvc4br](https://github.com/Lvc4br) |
| **Fred** | [@Csx-Santosz](https://github.com/Csx-Santosz) |
| **Bianca** | [@Bianca2804](https://github.com/Bianca2804) |
| **Arthur** | [@Chiizo-quent](https://github.com/Chiizo-quent) |
| **Higor** | [@higormonteiro500-lab](https://github.com/higormonteiro500-lab) |

**Cadastro institucional:** [Equipe do Lab Técnico ETEC](https://github.com/Lab-Tecnico-Etec/lab-central/blob/main/equipe/README.md).

As responsabilidades individuais neste projeto não foram discriminadas; por isso, a página apresenta a composição oficial da equipe sem atribuir tarefas individuais não confirmadas.

## 🧩 Arquitetura do sistema

O fluxo funcional previsto é:

```text
Sensor de umidade do solo ─┐
                           ├─> Arduino UNO ──> Módulo relé ──> Bomba de irrigação
Sensor DHT11 ──────────────┘        │
                                    ├─> LED verde
                                    ├─> LED vermelho
                                    └─> D4 reservado (saída silenciada no firmware atual)
```

### Esquema lógico

![Esquema lógico do hardware](docs/esquema-logico-hardware.svg)

[Abrir esquema lógico em tamanho original](docs/esquema-logico-hardware.svg) · [Descrição da base de hardware](docs/hardware-base.md)

> O desenho é um esquema lógico preliminar derivado do firmware. Não é um diagrama elétrico validado e não deve ser usado isoladamente para reproduzir a ligação física.

## 🔌 Hardware e ligações

| Componente | Pino Arduino UNO | Função |
|---|---:|---|
| Sensor de umidade do solo | A0 | Leitura analógica do solo |
| DHT11 | D2 | Temperatura e umidade do ar |
| Saída reservada para buzzer (componente não confirmado) | D4 | Mantida silenciada no firmware público atual |
| LED verde | D5 | Sinalização de estado |
| LED vermelho | D6 | Sinalização de alerta/falha |
| Módulo relé | D7 | Controle da bomba |

### Componentes identificados

- Arduino UNO.
- Sensor analógico de umidade do solo.
- Sensor DHT11.
- Módulo relé (acionamento ativo em LOW no firmware).
- Saída D4 reservada para buzzer; presença física e tipo do componente ainda não confirmados. A saída permanece silenciada no firmware público atual.
- LED verde e LED vermelho.
- Bomba e alimentação compatíveis com a montagem física.

**Atenção:** tensão/corrente da bomba, fonte externa, modelo exato dos módulos, bornes, conexões e proteções elétricas ainda precisam ser confirmados na montagem. Não energize a bomba com base apenas nesta tabela ou no esquema lógico.

## ⚙️ Como funciona

1. O Arduino realiza uma leitura do sensor de solo a cada **2 segundos**.
2. Cada leitura de solo é calculada pela média de **10 amostras**, separadas por **10 ms**.
3. O valor é convertido em percentual usando a calibração configurada: **800 = seco** e **350 = úmido**.
4. Quando a umidade calculada fica em **30% ou menos**, o firmware pode iniciar a irrigação, desde que as condições de bloqueio estejam liberadas.
5. A bomba é desligada quando a umidade atinge **60% ou mais**.
6. O firmware usa **30 segundos como limite nominal** de acionamento contínuo: a verificação ocorre no ciclo de leitura, depois das leituras dos sensores, e pode desligar a bomba após esse marco. Após o desligamento, aplica intervalo de segurança nominal de **60 segundos**.
7. LEDs indicam estados e condições de falha; mensagens são enviadas pela Serial. O buzzer permanece silenciado no firmware atual.

### Parâmetros configurados

| Parâmetro | Valor |
|---|---:|
| Intervalo entre leituras | 2.000 ms |
| Amostras por média | 10 |
| Intervalo entre amostras | 10 ms |
| Calibração — seco | 800 |
| Calibração — úmido | 350 |
| Limiar de início | ≤ 30% |
| Limiar de parada | ≥ 60% |
| Limite nominal de tempo da bomba | 30.000 ms (verificado no ciclo de leitura) |
| Intervalo de segurança | 60.000 ms |
| Relé | Ativo em LOW |
| Falha do sensor de solo | Média ≤ 5 ou ≥ 1018 |
| Falha DHT11 | Temperatura ou umidade inválida (NaN) |

Os percentuais dependem da calibração e das condições do sensor/solo utilizados. Não representam uma escala universal de umidade.

## 💻 Código-fonte

O firmware completo está disponível no repositório:

**[Abrir firmware Arduino — estufa_inteligente.ino](firmware/estufa_inteligente.ino)**

- Plataforma: Arduino UNO.
- Linguagem: C++ para Arduino.
- Biblioteca externa utilizada: `DHT.h`.

### Como abrir

1. Instale a Arduino IDE.
2. Instale uma biblioteca compatível que forneça `DHT.h`.
3. Abra `firmware/estufa_inteligente.ino`.
4. Selecione a placa Arduino UNO e a porta correta.
5. Confira a montagem elétrica e as tensões antes de energizar qualquer atuador.

## 🧪 Testes e validação

A equipe relatou que o protótipo funcionou perfeitamente. Esse é um relato da equipe, não uma certificação nem uma validação independente.

Ainda não foram publicados resultados numéricos rastreáveis de leituras, ciclos de irrigação ou ensaios ambientais. A [matriz de testes T01–T14](docs/plano-ensaios-quantitativos-proteus.md) lista os cenários que precisam ser verificados e registrados.

### Pontos de atenção identificados na revisão do código

- O alarme de tempo máximo da bomba permanece ativo até reinicialização do Arduino.
- A falha do DHT11 sinaliza uma condição anormal, mas não bloqueia por si só a irrigação.
- A porcentagem do solo ainda pode ser impressa mesmo quando a leitura é classificada como inválida.
- Os valores de calibração 800/350 precisam ser documentados com medições da montagem real.

Esses pontos estão documentados para decisão da equipe; o firmware original foi preservado sem alteração funcional nesta revisão.

## 📚 Documentação e arquivos do projeto
- [Script de publicação de mídias](scripts/publicar-midias.ps1) — valida que qualquer MP4 não contenha áudio antes de permitir o envio. [Script de exportação sem áudio](scripts/gerar-video-sem-audio.ps1) — gera o derivado silenciado, valida a faixa de vídeo e a ausência de áudio, evita sobrescrever arquivos existentes e descarta metadados globais.
- [Plano de ensaios quantitativos e simulação Proteus](docs/plano-ensaios-quantitativos-proteus.md) — protocolo, matriz T01–T14 e folha de medições; execução ainda pendente.
- [Registro de decisões técnicas pendentes](docs/decisoes-tecnicas-pendentes.md) — decisões da equipe necessárias antes de modificar a lógica do firmware.

| Documento | Conteúdo |
|---|---|
| [Hardware base](docs/hardware-base.md) | Componentes e mapeamento de hardware |
| [Esquema lógico SVG](docs/esquema-logico-hardware.svg) | Representação visual preliminar do sistema |
| [Revisão do firmware](docs/revisao-firmware.md) | Análise estática, pontos de atenção e matriz de testes |
| [Relatório de validação](docs/relatorio-validacao.md) | Estado das evidências e validação |
| [Inventário de mídias](docs/inventario-midias.md) | Relação dos arquivos de foto e vídeo recebidos |
| [Estado atual](docs/estado-atual.md) | Entregas, limitações e próximas etapas |
| [Checklist de entrega](docs/checklist-entrega.md) | Critérios de aceite, segurança e gates para release 1.0.0 |
| [Decisões técnicas pendentes](docs/decisoes-tecnicas-pendentes.md) | Registro de aprovação das políticas de falha e calibração |
| [Plano operacional de fechamento](docs/fechamento-operacional-pendencias.md) | Dependências externas e critérios objetivos para encerrar apresentação e validação |
| [Plano de ensaios / Proteus](docs/plano-ensaios-quantitativos-proteus.md) | Procedimento de testes físicos e simulação |
| [Issue de consolidação](https://github.com/Lab-Tecnico-Etec/Estufa-Inteligente/issues/1) | Acompanhamento das pendências |

## 🔐 Segurança e limitações

- Confirme a tensão e a corrente nominais da bomba e a capacidade dos contatos do relé.
- Utilize fonte adequada à bomba; não presuma que o pino do Arduino pode alimentá-la.
- Confira isolamento, polaridade, conexões e proteção contra umidade.
- Não manipule circuitos energizados ou próximos de água.
- O esquema lógico não substitui um diagrama elétrico revisado por pessoa qualificada.
- A calibração deve ser refeita para o sensor e o substrato da montagem real.

## 🗺️ Organização do repositório

```text
Estufa-Inteligente/
├── README.md
├── firmware/
│   └── estufa_inteligente.ino
├── scripts/
│   ├── publicar-midias.ps1
│   └── gerar-video-sem-audio.ps1
├── docs/
│   ├── esquema-logico-hardware.svg
│   ├── hardware-base.md
│   ├── inventario-midias.md
│   ├── relatorio-validacao.md
│   ├── revisao-firmware.md
│   ├── estado-atual.md
│   ├── checklist-entrega.md
│   ├── decisoes-tecnicas-pendentes.md
│   └── plano-ensaios-quantitativos-proteus.md
└── evidencias/
    ├── fotos/
    └── videos/
```

---

<div align="center">

**Estufa Inteligente · Lab-Tecnico-Etec · 2026**

Projeto educacional de automação, sensores e sistemas embarcados.

</div>
