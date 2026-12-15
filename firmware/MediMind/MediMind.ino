/* =====================================================================
   MediMind - Kotak Obat Pintar 3 Sekat (Pagi, Siang, Malam)
   Proyek Sistem Benam - ESP32 + Firebase Realtime Database + Flutter
   ---------------------------------------------------------------------
   PETA PIN (sesuai CLAUDE.md)
     OLED 0,96" I2C (SSD1306) : SDA -> GPIO21, SCL -> GPIO22, VCC -> 3V3, GND -> GND
     RTC DS3231 (I2C)         : SDA -> GPIO21, SCL -> GPIO22, VCC -> 3V3, GND -> GND
     MC-38 Pagi               : kabel 1 -> GPIO32, kabel 2 -> GND
     MC-38 Siang              : kabel 1 -> GPIO33, kabel 2 -> GND
     MC-38 Malam              : kabel 1 -> GPIO25, kabel 2 -> GND
     LED Pagi                 : GPIO26 -> resistor 220 ohm -> LED -> GND
     LED Siang                : GPIO27 -> resistor 220 ohm -> LED -> GND
     LED Malam                : GPIO14 -> resistor 220 ohm -> LED -> GND
     Buzzer aktif             : (+) -> GPIO13, (-) -> GND
     Push button              : kaki 1 -> GPIO12, kaki 2 -> GND
                                (INPUT_PULLUP; jangan pasang pull-up eksternal ke 3V3)
     Daya                     : port USB ESP32 <- adaptor 5V 2A

   LIBRARY (Arduino IDE > Library Manager)
     - FirebaseClient (Mobizt, v2.1+)
     - WiFiManager (tzapu)
     - RTClib (Adafruit)
     - Adafruit SSD1306
     - Adafruit GFX Library
   Board: "ESP32 Dev Module" (paket esp32 by Espressif)

   SEBELUM UPLOAD:
     Salin secrets.example.h menjadi secrets.h di folder yang sama,
     lalu isi API Key, URL Realtime Database, dan akun perangkat Firebase.
   ===================================================================== */

// Harus di atas #include <FirebaseClient.h>
#define ENABLE_USER_AUTH
#define ENABLE_DATABASE

#include <Arduino.h>
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <WiFiManager.h>
#include <FirebaseClient.h>
#include <Wire.h>
#include <RTClib.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <Preferences.h>
#include <Ticker.h>
#include <time.h>
#include "secrets.h"

// ---------- 1. PIN PERANGKAT KERAS ----------
const uint8_t PIN_SDA     = 21;
const uint8_t PIN_SCL     = 22;
const uint8_t PIN_REED[3] = {32, 33, 25};   // pagi, siang, malam
const uint8_t PIN_LED[3]  = {26, 27, 14};   // pagi, siang, malam
const uint8_t PIN_BUZZER  = 13;
const uint8_t PIN_TOMBOL  = 12;             // INPUT_PULLUP (tombol ke GND)

// ---------- 2. KONSTANTA ATURAN & WAKTU ----------
const long BATAS_AWAL     = 1800;           // <= 30 menit sebelum jadwal = tepat waktu
const long BATAS_TEPAT    = 600;            // <= 10 menit setelah jadwal = tepat waktu
const long BATAS_TERLEWAT = 1800;           // > 30 menit setelah jadwal = terlewat
const long ZONA_WIB       = 7L * 3600;      // UTC+7 (WIB)

const unsigned long INTERVAL_CEK_SEMUA      = 500UL;
const unsigned long INTERVAL_LED_BUZZER     = 50UL;
const unsigned long INTERVAL_TOMBOL         = 30UL;
const unsigned long INTERVAL_OLED           = 1000UL;
const unsigned long INTERVAL_KONEKSI        = 30000UL;
const unsigned long INTERVAL_OWNER_UNPAIRED = 5000UL;
const unsigned long INTERVAL_OWNER_PAIRED   = 10000UL;
const unsigned long INTERVAL_MUTE           = 2000UL;
const unsigned long INTERVAL_RIWAYAT_QUEUE  = 1500UL;
const unsigned long INTERVAL_NTP            = 6UL * 3600UL * 1000UL;
const unsigned long INTERVAL_BIP_MS         = 500UL;
const uint32_t      DURASI_BIP_MS           = 250;

const unsigned long TAHAN_UNPAIR_MS         = 3000UL;
const unsigned long TAHAN_RESET_WIFI_MS     = 8000UL;
const unsigned long TIMEOUT_PORTAL_MS       = 180000UL;

const char* NAMA[3]       = {"PAGI", "SIANG", "MALAM"};
const char* KUNCI_DB[3]   = {"pagi", "siang", "malam"};
const char* KUNCI_PREF[3]    = {"j0", "j1", "j2"};
const char* KUNCI_STAT[3]    = {"s0", "s1", "s2"};
const char* KUNCI_LEWATI[3]  = {"l0", "l1", "l2"};
const char* KUNCI_RQ_PATH[3] = {"rqP0", "rqP1", "rqP2"};
const char* KUNCI_RQ_BODY[3] = {"rqB0", "rqB1", "rqB2"};

enum Status { MENUNGGU, ALARM, TEPAT, TERLAMBAT, TERLEWAT };
// Teks harus persis sama dengan CLAUDE.md dan aplikasi Flutter
const char* TEKS_DB[]   = {"Menunggu", "Waktunya minum", "Tepat waktu", "Terlambat", "Terlewat"};
const char* TEKS_OLED[] = {"tunggu", "MINUM!", "tepat", "telat", "lewat"};

// ---------- 3. STATUS RUNTIME ----------
long     jadwal[3]       = {7L * 3600, 12L * 3600, 19L * 3600};
Status   status[3]       = {MENUNGGU, MENUNGGU, MENUNGGU};
bool     terbukaTadi[3]  = {false, false, false};
// true = jendela minum hari ini sudah lewat saat jadwal diubah / kotak baru dipairing,
// jadi sekat ini tidak dihitung "Terlewat" hari ini (direset tiap 00:00)
bool     lewatiHariIni[3] = {false, false, false};
// true = jadwal sekat ini diubah sebelum pemulihan status saat boot selesai; pemulihan dari
// Firebase tidak boleh menimpa hasil penerapan jadwal baru tersebut.
bool     jadwalDiubahSaatSinkron[3] = {false, false, false};
int      hariTerakhir    = -1;
bool     buzzerDiam      = false;

char     idKotak[16]        = "MM-000000";
char     kodePairing[8]     = "000000";
String   ownerUid           = "";
bool     sudahPairing       = false;
bool     perluUnpair        = false;
bool     adaRiwayatTertunda[3]  = {false, false, false};
int      slotRiwayatSedangKirim = -1;
bool     sedangTahanTombol      = false;
unsigned long durasiTahanTombol = 0;

// ---------- 4. OBJEK PERIPHERAL & FIREBASE ----------
RTC_DS3231 rtc;
Adafruit_SSD1306 oled(128, 64, &Wire, -1);
Preferences pref;
WiFiManager wm;
Ticker buzzerOffTicker;
bool rtcAda  = false;
bool oledAda = false;

WiFiClientSecure sslAksi;
WiFiClientSecure sslStream;
using AsyncClient = AsyncClientClass;
AsyncClient clientAksi(sslAksi);
AsyncClient clientStream(sslStream);

UserAuth userAuth(FIREBASE_API_KEY, FIREBASE_DEVICE_EMAIL, FIREBASE_DEVICE_PASSWORD);
FirebaseApp app;
RealtimeDatabase Database;

bool firebaseDiinisialisasi    = false;
bool streamAktif               = false;
bool sinkronAwalSelesai        = false;
bool streamJadwalPertamaSelesai = false;
bool statusPulihDariFlash      = false;
bool statusAwalTersinkron      = false;
bool baruMasukPemilik          = false;
bool perluKirimStatusSetelahPulih = false;
bool menungguResetMute         = false;
bool rtcPerluSinkron           = false;
bool ntpSudahSinkron           = false;

unsigned long tCekSemua  = 0;
unsigned long tLedBuzzer = 0;
unsigned long tTombol    = 0;
unsigned long tOled      = 0;
unsigned long tKoneksi   = 0;
unsigned long tOwner     = 0;
unsigned long tMute          = 0;
unsigned long tRiwayatQueue  = 0;
unsigned long tRiwayatMulai  = 0;
unsigned long tNtp           = 0;
unsigned long tBipTerakhir = 0;
unsigned long portalMulaiMs = 0;
unsigned long tMulaiBoot    = 0;

// Deklarasi fungsi & variabel lintas tab (.ino)
extern const char* WM_CUSTOM_HEAD;
Status statusDariTeks(const String& teks);
bool statusSudahSelesai(Status s);
void ubahStatus(int i, Status baru);
void hasilAksiCallback(AsyncResult &aResult);
void streamJadwalCallback(AsyncResult &aResult);
void cekOwnerCallback(AsyncResult &aResult);
void cekMuteCallback(AsyncResult &aResult);
void unpairCallback(AsyncResult &aResult);
void pulihkanStatusCallback(AsyncResult &aResult);
void pulihkanRiwayatCallback(AsyncResult &aResult);
void resetMuteCallback(AsyncResult &aResult);
void riwayatQueueCallback(AsyncResult &aResult);
void tampilOled();
void tampilPortalSetupOled(WiFiManager *myWiFiManager);

// =====================================================================
// 8. SETUP & LOOP (TANPA delay() DI LOOP)
// =====================================================================
void setup() {
  Serial.begin(115200);
  delay(200);
  Serial.println("\n=== MediMind (Firebase) mulai ===");

  for (int i = 0; i < 3; i++) {
    pinMode(PIN_REED[i], INPUT_PULLUP);
    pinMode(PIN_LED[i], OUTPUT);
    digitalWrite(PIN_LED[i], LOW);
    terbukaTadi[i] = digitalRead(PIN_REED[i]) == HIGH;
  }
  pinMode(PIN_BUZZER, OUTPUT);
  digitalWrite(PIN_BUZZER, LOW);
  pinMode(PIN_TOMBOL, INPUT_PULLUP);

  Wire.begin(PIN_SDA, PIN_SCL);
  oledAda = oled.begin(SSD1306_SWITCHCAPVCC, 0x3C);
  if (oledAda) {
    oled.clearDisplay();
    oled.setTextColor(SSD1306_WHITE);
    oled.setTextSize(1);
    oled.setCursor(0, 0);
    oled.println("MediMind...");
    oled.display();
  } else {
    Serial.println("OLED tidak terdeteksi (cek alamat 0x3C dan kabel)");
  }

  rtcAda = rtc.begin();
  if (!rtcAda) {
    rtcPerluSinkron = true;
    Serial.println("RTC DS3231 tidak terdeteksi (cek kabel I2C)");
  } else if (rtc.lostPower()) {
    rtcPerluSinkron = true;
    rtc.adjust(DateTime(F(__DATE__), F(__TIME__)));
  }

  pref.begin("medimind", false);
  for (int i = 0; i < 3; i++) {
    jadwal[i] = pref.getLong(KUNCI_PREF[i], jadwal[i]);
    adaRiwayatTertunda[i] = (pref.getString(KUNCI_RQ_PATH[i], "").length() > 0);
  }
  buatIdentitasKotak();
  perluUnpair = pref.getBool("unpair", false);
  ownerUid = perluUnpair ? String("") : pref.getString("ownerUid", "");
  sudahPairing = (ownerUid.length() > 0);

  sslAksi.setInsecure();
  sslStream.setInsecure();

  WiFi.mode(WIFI_STA);
  wm.setTitle("MediMind WiFi Setup");
  wm.setConnectTimeout(10);
  wm.setSaveConnectTimeout(8);
  wm.setConfigPortalBlocking(false);
  wm.setCustomHeadElement(WM_CUSTOM_HEAD);
  wm.setAPCallback(tampilPortalSetupOled);
  if (wm.autoConnect("MediMind-Setup")) {
    Serial.println("WiFi tersambung: " + WiFi.localIP().toString());
    sinkronJam();
    inisialisasiFirebase();
  } else {
    portalMulaiMs = millis();
    Serial.println("Portal MediMind-Setup aktif (non-blocking)");
  }
  muatStatusHariIni();
  tMulaiBoot = millis();
}

void loop() {
  if (wm.getConfigPortalActive()) {
    if (wm.process()) {
      Serial.println("WiFi tersambung via portal: " + WiFi.localIP().toString());
      sinkronJam();
      inisialisasiFirebase();
      tampilOled();
    } else if (millis() - portalMulaiMs >= TIMEOUT_PORTAL_MS) {
      Serial.println("Portal WiFi timeout (3 menit), masuk Mode Offline");
      wm.stopConfigPortal();
      tampilOled();
    }
  }

  if (WiFi.status() == WL_CONNECTED && firebaseDiinisialisasi) {
    app.loop();
    if (app.ready() && !sinkronAwalSelesai) {
      sinkronAwalSelesai = true;
      mulaiStreamJadwal();
      if (perluUnpair) {
        kirimUnpairKeServer();
        statusAwalTersinkron = true;
      } else {
        cekOwner();
      }
      tKoneksi = millis() - INTERVAL_KONEKSI + 3000UL;
      tOwner = millis();
    }
  }

  unsigned long skrg = millis();

  if (skrg - tCekSemua >= INTERVAL_CEK_SEMUA) {
    tCekSemua = skrg;
    cekSemua();
  }
  if (skrg - tLedBuzzer >= INTERVAL_LED_BUZZER) {
    tLedBuzzer = skrg;
    aturLedBuzzer();
  }
  if (skrg - tTombol >= INTERVAL_TOMBOL) {
    tTombol = skrg;
    cekTombol();
  }
  if (skrg - tOled >= INTERVAL_OLED) {
    tOled = skrg;
    tampilOled();
  }
  if (skrg - tKoneksi >= INTERVAL_KONEKSI) {
    tKoneksi = skrg;
    jagaKoneksi();
  }
  unsigned long intervalOwner = (perluUnpair || !sudahPairing)
      ? INTERVAL_OWNER_UNPAIRED
      : INTERVAL_OWNER_PAIRED;
  if (firebaseSiap() && (skrg - tOwner >= intervalOwner)) {
    tOwner = skrg;
    if (perluUnpair) {
      kirimUnpairKeServer();
    } else {
      cekOwner();
    }
  }
  if (adaAlarmBerbunyi() && firebaseSiap() && (skrg - tMute >= INTERVAL_MUTE)) {
    tMute = skrg;
    if (menungguResetMute) {
      String path = pathPerangkat() + "/muteBuzzer";
      Database.set<bool>(clientAksi, path.c_str(), false, resetMuteCallback, "resetMute");
    } else {
      cekMuteRemote();
    }
  }
  if (skrg - tRiwayatQueue >= INTERVAL_RIWAYAT_QUEUE) {
    tRiwayatQueue = skrg;
    prosesAntreanRiwayat();
  }
  if (skrg - tNtp >= INTERVAL_NTP) {
    tNtp = skrg;
    sinkronJam();
  }
}

