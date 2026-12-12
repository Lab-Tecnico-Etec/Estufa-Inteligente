// ==========================================
// ESTUFA INTELIGENTE
// SISTEMA AUTOMATICO DE IRRIGACAO
// Arduino UNO
// ==========================================

#include <DHT.h>

// PINOS
const byte PINO_SOLO = A0;
const byte PINO_DHT = 2;
const byte PINO_BUZZER = 4;
const byte LED_VERDE = 5;
const byte LED_VERMELHO = 6;
const byte PINO_RELE = 7;

// SENSOR DHT11
#define DHTTYPE DHT11
DHT dht(PINO_DHT, DHTTYPE);

// CONFIGURACAO DO RELE
const byte RELE_ON = LOW;
const byte RELE_OFF = HIGH;

// CALIBRACAO DO SENSOR DE SOLO
const int VALOR_SECO = 800;
const int VALOR_UMIDO = 350;

// LIMITES DE UMIDADE
const int LIMIAR_SECO = 30;
const int LIMIAR_UMIDO = 60;

// TEMPOS
const unsigned long INTERVALO_LEITURA = 2000;
const unsigned long TEMPO_MAXIMO_BOMBA = 30000;
const unsigned long INTERVALO_IRRIGACAO = 60000;

// VARIAVEIS DE CONTROLE
unsigned long tempoAnterior = 0;
unsigned long tempoInicioMotor = 0;
unsigned long tempoUltimoDesligamento = 0;

bool motorLigado = false;
bool bloqueioReinicio = false;

bool falhaSolo = false;
bool falhaDHT = false;
bool alarmeBomba = false;

// CONTROLE DA SIRENE
unsigned long tempoSirene = 0;
bool tomAgudo = false;

// ==========================================
// LEITURA DO SENSOR DE SOLO
// ==========================================

int lerSolo() {

  long soma = 0;

  for (byte i = 0; i < 10; i++) {
    soma += analogRead(PINO_SOLO);
    delay(10);
  }

  return soma / 10;
}

// ==========================================
// CONVERSAO PARA PORCENTAGEM
// ==========================================

int converterUmidade(int valor) {

  int percentual = map(
    valor,
    VALOR_SECO,
    VALOR_UMIDO,
    0,
    100
  );

  return constrain(percentual, 0, 100);
}

// ==========================================
// CONTROLE DOS LEDS
// ==========================================

void atualizarLeds() {

  if (motorLigado || falhaSolo || falhaDHT || alarmeBomba) {

    digitalWrite(LED_VERDE, LOW);
    digitalWrite(LED_VERMELHO, HIGH);

  } else {

    digitalWrite(LED_VERDE, HIGH);
    digitalWrite(LED_VERMELHO, LOW);

  }
}

// ==========================================
// CONTROLE DA SIRENE
// ==========================================

void controlarSirene() {

  if (falhaSolo || falhaDHT || alarmeBomba) {

    unsigned long agora = millis();

    if (agora - tempoSirene >= 400) {

      tempoSirene = agora;

      if (tomAgudo) {
        tone(PINO_BUZZER, 3000);
      } else {
        tone(PINO_BUZZER, 1500);
      }

      tomAgudo = !tomAgudo;
    }

  } else {

    noTone(PINO_BUZZER);
  }
}

// ==========================================
// LIGAR MOTOR
// ==========================================

void ligarMotor() {

  digitalWrite(PINO_RELE, RELE_ON);

  motorLigado = true;

  tempoInicioMotor = millis();

  atualizarLeds();

  Serial.println("MOTOR: LIGADO");
  Serial.println("IRRIGACAO INICIADA");
}

// ==========================================
// DESLIGAR MOTOR
// ==========================================

void desligarMotor() {

  if (motorLigado) {

    digitalWrite(PINO_RELE, RELE_OFF);

    motorLigado = false;

    tempoUltimoDesligamento = millis();

    bloqueioReinicio = true;

    atualizarLeds();

    Serial.println("MOTOR: DESLIGADO");
  }
}

// ==========================================
// INICIALIZACAO
// ==========================================

void setup() {

  Serial.begin(9600);

  digitalWrite(PINO_RELE, RELE_OFF);
  pinMode(PINO_RELE, OUTPUT);

  pinMode(PINO_SOLO, INPUT);
  pinMode(LED_VERDE, OUTPUT);
  pinMode(LED_VERMELHO, OUTPUT);
  pinMode(PINO_BUZZER, OUTPUT);

  digitalWrite(LED_VERDE, LOW);
  digitalWrite(LED_VERMELHO, LOW);
  digitalWrite(PINO_BUZZER, LOW);

  dht.begin();

  delay(2000);

  Serial.println("==============================");
  Serial.println("ESTUFA INTELIGENTE");
  Serial.println("SISTEMA AUTOMATICO DE IRRIGACAO");
  Serial.println("Inicializacao concluida");
  Serial.println("==============================");
}

// ==========================================
// LOOP PRINCIPAL
// ==========================================

void loop() {

  unsigned long agora = millis();

  // CONTROLE DA SIRENE
  // Funciona mesmo fora do intervalo de leitura
  controlarSirene();

  if (agora - tempoAnterior >= INTERVALO_LEITURA) {

    tempoAnterior = agora;

    // LEITURA DO SENSOR DE SOLO

    int leitura = lerSolo();

    // VERIFICAR FALHA DO SENSOR DE SOLO

    if (leitura <= 5 || leitura >= 1018) {

      Serial.println("ERRO: FALHA NO SENSOR DE SOLO");

      falhaSolo = true;

      if (motorLigado) {
        desligarMotor();
      }

      atualizarLeds();

    } else {

      if (falhaSolo) {
        Serial.println("SENSOR DE SOLO NORMALIZADO");
      }

      falhaSolo = false;

    }

    // LEITURA DO DHT11

    float temperatura = dht.readTemperature();
    float umidadeAr = dht.readHumidity();

    if (isnan(temperatura) || isnan(umidadeAr)) {

      if (!falhaDHT) {
        Serial.println("ALERTA: FALHA NO DHT11");
      }

      falhaDHT = true;

    } else {

      if (falhaDHT) {
        Serial.println("DHT11 NORMALIZADO");
      }

      falhaDHT = false;

    }

    // CONVERSAO DA UMIDADE DO SOLO

    int umidadeSolo = converterUmidade(leitura);

    // EXIBIR INFORMACOES

    Serial.println("------------------------------");

    Serial.print("Leitura do solo: ");
    Serial.println(leitura);

    Serial.print("Umidade do solo: ");
    Serial.print(umidadeSolo);
    Serial.println("%");

    if (!falhaDHT) {

      Serial.print("Temperatura: ");
      Serial.print(temperatura);
      Serial.println(" C");

      Serial.print("Umidade do ar: ");
      Serial.print(umidadeAr);
      Serial.println("%");

    } else {

      Serial.println("Dados ambientais indisponiveis");

    }

    // ======================================
    // CONTROLE DA BOMBA
    // ======================================

    agora = millis();

    // TEMPO MAXIMO DA BOMBA

    if (motorLigado &&
        agora - tempoInicioMotor >= TEMPO_MAXIMO_BOMBA) {

      Serial.println("ALERTA: TEMPO MAXIMO DA BOMBA");

      alarmeBomba = true;

      desligarMotor();
    }

    // DESLIGAR QUANDO O SOLO ESTIVER UMIDO

    else if (motorLigado &&
             !falhaSolo &&
             umidadeSolo >= LIMIAR_UMIDO) {

      Serial.println("UMIDADE IDEAL ATINGIDA");

      desligarMotor();
    }

    // LIGAR QUANDO O SOLO ESTIVER SECO

    else if (!motorLigado &&
             !falhaSolo &&
             !alarmeBomba &&
             umidadeSolo <= LIMIAR_SECO) {

      if (!bloqueioReinicio ||
          agora - tempoUltimoDesligamento >= INTERVALO_IRRIGACAO) {

        bloqueioReinicio = false;

        ligarMotor();

      } else {

        Serial.println("AGUARDANDO INTERVALO DE SEGURANCA");

      }
    }

    // ATUALIZAR LEDS

    atualizarLeds();

    // EXIBIR ESTADO

    Serial.print("Estado: ");

    if (falhaSolo) {
      Serial.println("FALHA NO SENSOR DE SOLO");
    }

    else if (falhaDHT) {
      Serial.println("FALHA NO DHT11");
    }

    else if (alarmeBomba) {
      Serial.println("ALERTA: TEMPO MAXIMO ATINGIDO");
    }

    else if (motorLigado) {
      Serial.println("IRRIGANDO");
    }

    else {
      Serial.println("AGUARDANDO");
    }

    Serial.println("------------------------------");
  }
}
