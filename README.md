# Estufa Inteligente — Sistema Automático de Irrigação

Projeto educacional baseado em Arduino UNO para monitoramento ambiental e irrigação automática.

> **Status:** protótipo funcional conforme relato da equipe. A documentação técnica está em consolidação; resultados numéricos e validação elétrica detalhada permanecem pendentes.

## Estrutura

- [Firmware Arduino](firmware/estufa_inteligente.ino)
- [Mapeamento e esquema-base do hardware](docs/hardware-base.md)
- [Esquema lógico em SVG](docs/esquema-logico-hardware.svg)
- [Inventário de mídias](docs/inventario-midias.md)
- [Relatório de validação funcional](docs/relatorio-validacao.md)
- `evidencias/fotos/`: fotografias originais (publicação pendente)
- `evidencias/videos/`: vídeo original e cópia sem áudio (publicação pendente)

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

## Organização

Este repositório é o espaço independente do projeto Estufa Inteligente na organização Lab-Tecnico-Etec. O material anteriormente registrado em `lab-central` será mantido até a migração e conferência integral.
