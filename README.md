# Estufa Inteligente — Sistema Automático de Irrigação

Projeto educacional baseado em Arduino UNO para monitoramento ambiental e irrigação automática.

> **Status:** protótipo funcional conforme relato da equipe. A documentação técnica está em consolidação; resultados numéricos e validação elétrica detalhada permanecem pendentes.

## Código-fonte

O código do Arduino está disponível em:

- **[Abrir firmware completo — estufa_inteligente.ino](firmware/estufa_inteligente.ino)**

O firmware utiliza a biblioteca `DHT.h` e implementa leitura do sensor de solo, monitoramento DHT11, acionamento do relé, LEDs, buzzer e proteções de tempo.

## Equipe e organização

O projeto está hospedado na organização **Lab-Tecnico-Etec**.

- [Abrir a página da organização](https://github.com/Lab-Tecnico-Etec)
- [Consultar os integrantes/membros da organização no GitHub](https://github.com/orgs/Lab-Tecnico-Etec/people)

**Observação:** a página pública da organização informa que não há membros públicos visíveis. Isso pode ocorrer porque os membros mantêm a associação privada; a integração disponível não consegue consultar essa lista privada. Para publicar os nomes corretamente, um proprietário deve exportar a relação de membros (CSV/JSON) pela interface do GitHub e confirmar quem participou diretamente deste projeto. Não inferir nomes pela autoria de commits.

## Fotos e vídeos do protótipo

**As mídias originais ainda não estão publicadas neste repositório.** Os arquivos foram inventariados, mas precisam ser enviados para que apareçam aqui.

Pastas planejadas:
- [`evidencias/fotos/`](evidencias/fotos/) — destino das 7 fotografias originais.
- [`evidencias/videos/`](evidencias/videos/) — destino do vídeo original e da cópia sem áudio.

Consulte o [inventário de mídias](docs/inventario-midias.md) e a [Issue #1 — completar publicação das evidências](https://github.com/Lab-Tecnico-Etec/Estufa-Inteligente/issues/1).

## Documentação técnica

- [Mapeamento e esquema-base do hardware](docs/hardware-base.md)
- [Esquema lógico em SVG](docs/esquema-logico-hardware.svg)
- [Inventário de mídias](docs/inventario-midias.md)
- [Relatório de validação funcional](docs/relatorio-validacao.md)
- [Revisão estática do firmware e matriz de testes](docs/revisao-firmware.md)
- [Estado atual e pendências do projeto](docs/estado-atual.md)

## Hardware identificado no firmware

| Componente | Pino |
|---|---:|
| Sensor de umidade do solo | A0 |
| DHT11 | D2 |
| Buzzer | D4 |
| LED verde | D5 |
| LED vermelho | D6 |
| Módulo relé | D7 |

O esquema disponível é lógico e preliminar. Não substitui o diagrama elétrico validado da montagem física.

## Funcionamento programado

- Leitura do solo a cada 2.000 ms, com média de 10 amostras.
- Calibração: 800 = seco; 350 = úmido.
- Início da irrigação em umidade calculada menor ou igual a 30%.
- Desligamento ao atingir 60% ou mais.
- Tempo máximo da bomba: 30.000 ms.
- Intervalo de segurança após desligamento: 60.000 ms.
- Relé ativo em LOW.
- Detecção de falhas no sensor de solo e no DHT11, com sinalização por LEDs e buzzer.

## Requisitos

- Arduino UNO.
- Sensor analógico de umidade do solo.
- DHT11.
- Módulo relé compatível com a carga utilizada.
- Buzzer e dois LEDs.
- Biblioteca Arduino compatível com `DHT.h`.

## Validação

A equipe informou que o projeto funcionou perfeitamente. Esse registro representa o relato recebido, não uma certificação nem uma validação quantitativa independente. Não foram fornecidos dados de médias, leituras ambientais ou duração real dos ciclos; nenhum valor experimental foi estimado.

## Segurança

Não use o esquema lógico como instrução definitiva de montagem elétrica. Tensão/corrente da bomba, fonte, bornes do relé, alimentação e proteções precisam ser confirmados antes de reproduzir a montagem.

## Organização do repositório

Este é o repositório independente do projeto Estufa Inteligente na organização Lab-Tecnico-Etec. O material anteriormente registrado em `lab-central` será mantido até a migração e conferência integral.
