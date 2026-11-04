/**
 * sensacare_scanner.ino — ESP32 + MLX90614 contactless thermometer BLE peripheral.
 * Reads object temperature, packs into an 8-byte notify packet, and sends it
 * every 500 ms over the GATT characteristic defined in lib/services/ble.dart.
 *
 * Board: ESP32 Dev Module  |  Library: NimBLE, Adafruit_MLX90614
 *
 * Wiring: SDA → GPIO 21, SCL → GPIO 22 (default I²C), VCC → 3.3 V.
 * Battery ADC on GPIO 34 (voltage divider 100k/100k from LiPo → GND).
 *
 * ponytail: single-sensor MVP; add BMP280 (SpO₂ proxy via altitude-corrected HR)
 * only when the proposal confirms a pulse-oximeter requirement.
 */

#include <NimBLEDevice.h>
#include <Adafruit_MLX90614.h>
#include <Wire.h>

// Must match lib/services/ble.dart
#define SVC_UUID   "5e7a0001-6b1d-4c2a-9a51-5e45ac0ca2e1"
#define CHAR_UUID  "5e7a0002-6b1d-4c2a-9a51-5e45ac0ca2e1"
#define DEV_NAME   "SENSACARE-SCAN"

#define BAT_PIN    34
#define FW_MAJOR   1
#define FW_MINOR   0
#define INTERVAL   500  // ms between readings

Adafruit_MLX90614 mlx;
NimBLECharacteristic* pChar = nullptr;
uint8_t seq = 0;

uint8_t batteryPercent() {
  // ADC reading → voltage (100k/100k divider) → LiPo % (linear approximation)
  float v = analogRead(BAT_PIN) * 2.0 * 3.3 / 4095.0;
  return constrain(map((int)(v * 100), 310, 420, 0, 100), 0, 100);
}

void setup() {
  Serial.begin(115200);
  Wire.begin();

  if (!mlx.begin()) {
    Serial.println("MLX90614 not found — halting");
    while (true) delay(1000);
  }

  NimBLEDevice::init(DEV_NAME);
  NimBLEDevice::setSecurityAuth(true, true, true);  // bonding + MITM + SC (LE Secure Connections)
  NimBLEServer* pSrv = NimBLEDevice::createServer();
  NimBLEService* pSvc = pSrv->createService(SVC_UUID);
  pChar = pSvc->createCharacteristic(
      CHAR_UUID,
      NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::NOTIFY | NIMBLE_PROPERTY::READ_ENC
  );
  pSvc->start();

  NimBLEAdvertising* pAdv = NimBLEDevice::getAdvertising();
  pAdv->addServiceUUID(SVC_UUID);
  pAdv->setScanResponse(true);
  pAdv->start();
  Serial.println("BLE advertising as " DEV_NAME);
}

void loop() {
  float objC = mlx.readObjectTempC();
  if (isnan(objC)) { delay(INTERVAL); return; }

  uint8_t buf[8];
  memcpy(buf, &objC, 4);       // float32 LE
  buf[4] = batteryPercent();
  buf[5] = FW_MAJOR;
  buf[6] = FW_MINOR;
  buf[7] = seq++;

  if (pChar->getSubscribedCount() > 0) {
    pChar->setValue(buf, 8);
    pChar->notify();
  }

  delay(INTERVAL);
}
