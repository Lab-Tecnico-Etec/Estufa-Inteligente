<div align="center">

# 🌱 Estufa Inteligente

### Automação de monitoramento e irrigação com Arduino UNO

Projeto desenvolvido por mim em colaboração com o **Lab Técnico ETEC**.

[Sobre](#-sobre-o-projeto) · [Galeria](#-galeria) · [Hardware](#-hardware-e-esquema) · [Código](#-código-fonte)

</div>

---

## 🌿 Sobre o projeto

A **Estufa Inteligente** é um projeto de automação que desenvolvi com a equipe do Lab Técnico ETEC. A proposta é monitorar as condições do ambiente e automatizar a irrigação de uma pequena estufa usando sensores, Arduino e uma bomba d'água.

O protótipo utiliza um sensor de umidade do solo para acompanhar a condição da terra e um sensor DHT11 para medir temperatura e umidade do ar. Com base na leitura do solo, o Arduino controla a irrigação por meio de um módulo relé.

### O que o projeto demonstra

- Leitura de sensores ambientais.
- Monitoramento da umidade do solo.
- Controle automático de uma bomba de irrigação.
- Programação de microcontroladores com Arduino.
- Integração entre hardware e software.

## 📸 Galeria

Fotos do protótipo desenvolvido:

![Protótipo da Estufa Inteligente](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2018.39.18%20%281%29.jpeg)

![Montagem da Estufa Inteligente](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2018.39.18.jpeg)

![Detalhes do projeto](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2018.45.33.jpeg)

![Protótipo em montagem](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2021.48.03%20%281%29.jpeg)

![Componentes do protótipo](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2021.48.03.jpeg)

![Sistema de irrigação](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2021.48.04%20%281%29.jpeg)

![Estufa Inteligente](evidencias/fotos/WhatsApp%20Image%202026-12-03%20at%2021.48.04.jpeg)

## 🔌 Hardware e esquema

**Componentes principais:**
- Arduino UNO
- Sensor de umidade do solo
- Sensor de temperatura e umidade DHT11
- Módulo relé
- Bomba de irrigação
- LEDs indicadores

### Esquema lógico

![Esquema lógico da Estufa Inteligente](docs/esquema-logico-hardware.svg)

[Ver esquema em tamanho original](docs/esquema-logico-hardware.svg)

*O desenho representa a lógica de funcionamento e as conexões de sinal identificadas no projeto. Para reproduzir a montagem física, confira também os componentes e a alimentação utilizados no protótipo.*

## 💻 Código-fonte

O firmware do projeto está disponível aqui:

**[Abrir código Arduino — estufa_inteligente.ino](firmware/estufa_inteligente.ino)**

O programa realiza a leitura dos sensores e controla a irrigação conforme os parâmetros configurados no código.

### Como executar

1. Abra o arquivo na Arduino IDE.
2. Instale uma biblioteca compatível com o sensor DHT11 (DHT.h).
3. Selecione a placa Arduino UNO.
4. Confira as ligações e a alimentação dos componentes antes de energizar o circuito.

## 👥 Projeto em equipe

Desenvolvido no contexto do **Lab Técnico ETEC**.

- Luca Toniolo — [@Lvc4br](https://github.com/Lvc4br)
- Fred — [@Csx-Santosz](https://github.com/Csx-Santosz)
- Bianca — [@Bianca2804](https://github.com/Bianca2804)
- Arthur — [@Chiizo-quent](https://github.com/Chiizo-quent)
- Higor — [@higormonteiro500-lab](https://github.com/higormonteiro500-lab)

---

<div align="center">

**Estufa Inteligente · Lab Técnico ETEC · 2026**

Projeto educacional de automação, sensores e sistemas embarcados.

</div>
