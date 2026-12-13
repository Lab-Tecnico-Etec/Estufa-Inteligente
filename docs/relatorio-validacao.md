# Relatório de validação funcional — Estufa Inteligente

## 1. Identificação

- Projeto: Estufa Inteligente — sistema automático de irrigação.
- Controlador declarado no firmware: Arduino UNO.
- Firmware: `firmware/estufa_inteligente.ino`.
- Data de recebimento do relato de funcionamento: 12/12/2026.

## 2. Resultado informado pela equipe

A equipe informou que **o projeto funcionou perfeitamente**. O resultado é registrado como declaração da equipe responsável pelo desenvolvimento e demonstração do protótipo.

## 3. Evidências disponíveis

- Código-fonte Arduino recebido e publicado neste repositório.
- [Sete fotografias publicadas](../evidencias/fotos/), mostrando a maquete da estufa e a montagem eletrônica em protoboard.
- [Vídeo original publicado](../evidencias/videos/WhatsApp%20Video%202026-12-03%20at%2018.45.33.mp4); a cópia sem áudio ainda não está publicada.
- Inventário e observações visuais em [inventario-midias.md](inventario-midias.md).

## 4. Comportamento especificado no firmware

O código define leitura do sensor de solo a cada 2 segundos, média de dez amostras, leitura do DHT11, acionamento de irrigação com limiar de solo seco de 30%, desligamento ao atingir 60%, limite de 30 segundos por acionamento e intervalo de segurança de 60 segundos. Também define indicação por LEDs e alarme sonoro para falhas.

Esses parâmetros são os valores programados no firmware recebido; não devem ser confundidos com medições experimentais.

## 5. Dados de ensaio ainda não recebidos

Para completar a validação quantitativa, anexar quando disponíveis:

- Tabela de leituras do sensor de solo em condições secas e úmidas.
- Temperatura e umidade do ar observadas.
- Quantidade de ciclos de irrigação executados durante os testes.
- Duração real de cada acionamento da bomba.
- Médias, mínimo, máximo e condições ambientais das medições.
- Registro de falhas simuladas e resposta do sistema.
- Data, local, responsáveis e procedimento dos ensaios.

## 6. Conclusão

O funcionamento bem-sucedido está registrado conforme relato explícito da equipe. A documentação técnica está em andamento e poderá ser ampliada com dados de teste, circuito Proteus e confirmação das ligações físicas. As sete fotografias e o vídeo original já estão publicados; isso documenta a montagem e a demonstração, mas não comprova por si só os resultados quantitativos. Nenhum resultado numérico foi estimado ou inventado.

## 7. Limites do relatório

Este documento não é laudo de segurança elétrica nem certificação. O esquema lógico não substitui o diagrama elétrico validado e não deve ser usado isoladamente para reproduzir a montagem.
