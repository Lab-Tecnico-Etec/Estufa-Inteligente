# Relatório de validação funcional — Estufa Inteligente

## 1. Identificação

- Projeto: Estufa Inteligente — sistema automático de irrigação.
- Controlador declarado no firmware: Arduino UNO.
- Firmware: `firmware/estufa_inteligente.ino`.
- Data de recebimento do relato de funcionamento: 12/12/2026.

## 2. Resultado informado pela equipe

A equipe informou que **o projeto funcionou perfeitamente**. O resultado é registrado como declaração da equipe responsável pelo desenvolvimento e demonstração do protótipo, sem ser tratado como certificação ou validação independente.

## 3. Evidências disponíveis

- Código-fonte Arduino recebido e publicado neste repositório.
- [Sete fotografias publicadas](../evidencias/fotos/), mostrando a maquete e a montagem eletrônica.
- O vídeo original foi removido da branch pública porque contém vozes de terceiros.
- A cópia sem áudio ainda não foi gerada nem publicada; não há atualmente vídeo público de demonstração.
- Inventário e política de privacidade em [inventario-midias.md](inventario-midias.md).

## 4. Comportamento especificado no firmware

O código define leitura do sensor de solo a cada 2 segundos, média de dez amostras, leitura do DHT11, acionamento de irrigação com limiar de solo seco de 30%, desligamento ao atingir 60%, limite nominal de 30 segundos por acionamento (verificado no ciclo de leitura após as leituras dos sensores, podendo ocorrer depois desse marco) e intervalo de segurança nominal de 60 segundos. O firmware atual mantém os alertas sonoros desativados; as indicações de estado e falha são visuais (LEDs) e seriais.

Esses parâmetros são valores programados no firmware recebido, não medições experimentais.

## 5. Dados de ensaio ainda não recebidos

Para completar a validação quantitativa, anexar quando disponíveis:

- Leituras brutas do sensor de solo em condições secas e úmidas.
- Temperatura e umidade do ar observadas.
- Quantidade de ciclos de irrigação executados.
- Duração real de cada acionamento da bomba.
- Médias, mínimo, máximo e condições ambientais.
- Registro de falhas simuladas e resposta do sistema.
- Data, local, responsáveis e procedimento dos ensaios.

## 6. Conclusão

O funcionamento bem-sucedido está registrado conforme relato explícito da equipe. A documentação técnica está organizada e os scripts de mídia passaram por revisão estática adicional, mas a validação quantitativa continua pendente. A apresentação pública também permanece incompleta até que uma cópia sem faixa de áudio seja gerada, verificada e publicada. Nenhum resultado numérico foi estimado ou inventado.

## 7. Limites do relatório

Este documento não é laudo de segurança elétrica nem certificação. O esquema lógico não substitui o diagrama elétrico validado e não deve ser usado isoladamente para reproduzir a montagem.
