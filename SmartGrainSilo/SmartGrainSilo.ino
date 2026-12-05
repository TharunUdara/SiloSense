#include <WiFi.h>
#include <Firebase_ESP_Client.h>
#include <Adafruit_AHTX0.h>
#include "secrets.h"

// Ultrasonic Sensor Pins
#define TRIG_PIN 5
#define ECHO_PIN 18

// === VALID DISTANCE RANGE (Edit these two values to match your silo tank height) ===
#define MIN_VALID_DISTANCE_CM 3.0    // Minimum sensor distance when silo is 100% full (cm)
#define MAX_VALID_DISTANCE_CM 15.0  // Maximum sensor distance when silo is 0% empty (cm)

Adafruit_AHTX0 aht;
FirebaseData fbdo;
FirebaseAuth auth;
FirebaseConfig config;
FirebaseJson json;

unsigned long prevSensorMillis = 0;
unsigned long prevFirebaseMillis = 0;
unsigned long prevWifiRetryMillis = 0;
float lastValidDistance = 25.0; // Fallback last known valid reading

void setup() {
  Serial.begin(115200);
  delay(500);

  pinMode(TRIG_PIN, OUTPUT);
  pinMode(ECHO_PIN, INPUT);

  // Initialize I2C Sensor (AHT10)
  if (!aht.begin()) {
    Serial.println("Could not find AHT10 sensor! Check wiring.");
    while (1) delay(10);
  }

  // Configure Wi-Fi Station mode
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false); // Prevent radio power-save drops on phone hotspots
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  Serial.print("Connecting to Wi-Fi");
  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 24) {
    Serial.print(".");
    delay(500);
    attempts++;
  }

  if (WiFi.status() == WL_CONNECTED) {
    Serial.print("\nWi-Fi Connected! IP: ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.printf("\nWi-Fi failed (Status Code: %d). Check 2.4GHz Extend Compatibility.\n", WiFi.status());
  }

  // Configure and initialize Firebase
  config.database_url = DATABASE_URL;
  config.signer.tokens.legacy_token = DATABASE_SECRET;
  fbdo.setBSSLBufferSize(4096, 1024);

  Firebase.begin(&config, &auth);
  Firebase.reconnectNetwork(true);
}

// Measure filtered distance in centimeters (takes 5 samples & ignores 0.0 timeouts)
float getDistanceCM() {
  float validSamples[3];
  int validCount = 0;

  for (int i = 0; i < 3; i++) {
    digitalWrite(TRIG_PIN, LOW);
    delayMicroseconds(2);
    digitalWrite(TRIG_PIN, HIGH);
    delayMicroseconds(10);
    digitalWrite(TRIG_PIN, LOW);

    long duration = pulseIn(ECHO_PIN, HIGH, 25000);
    if (duration > 0) {
      float d = duration * 0.034 / 2.0;
      if (d >= MIN_VALID_DISTANCE_CM && d <= MAX_VALID_DISTANCE_CM) {
        validSamples[validCount++] = d;
      }
    }
    delay(8);
  }

  if (validCount == 0) {
    return lastValidDistance;
  }

  // Sort samples and pick the median to eliminate sudden spikes
  for (int i = 0; i < validCount - 1; i++) {
    for (int j = i + 1; j < validCount; j++) {
      if (validSamples[j] < validSamples[i]) {
        float temp = validSamples[i];
        validSamples[i] = validSamples[j];
        validSamples[j] = temp;
      }
    }
  }

  lastValidDistance = validSamples[validCount / 2];
  return lastValidDistance;
}

void loop() {
  unsigned long currentMillis = millis();

  if (currentMillis - prevSensorMillis >= 250) {
    prevSensorMillis = currentMillis;

    sensors_event_t humidity, temp;
    aht.getEvent(&humidity, &temp);
    float distance = getDistanceCM();

    Serial.printf("Temp:%.1f,Humidity:%.1f,Distance:%.1f",
                  temp.temperature, humidity.relative_humidity, distance);

    if (WiFi.status() == WL_CONNECTED) {
      Serial.println(" | Status: Online");

      if (currentMillis - prevFirebaseMillis >= 450 && Firebase.ready()) {
        prevFirebaseMillis = currentMillis;
        json.set("temperature", round(temp.temperature * 10) / 10.0);
        json.set("humidity", round(humidity.relative_humidity * 10) / 10.0);
        json.set("distance_cm", round(distance * 10) / 10.0);

        if (!Firebase.RTDB.updateNode(&fbdo, "/silo_01", &json)) {
          Serial.print("Firebase Error: ");
          Serial.println(fbdo.errorReason());
        }
      }
    } else {
      Serial.printf(" | Wi-Fi Disconnected (Code: %d)\n", WiFi.status());
      if (currentMillis - prevWifiRetryMillis >= 5000) {
        prevWifiRetryMillis = currentMillis;
        WiFi.disconnect();
        WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
      }
    }
  }
}