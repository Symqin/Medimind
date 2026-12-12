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
const unsigned long INTERVAL_LED_BUZZER     = 100UL;
const unsigned long INTERVAL_TOMBOL         = 30UL;
const unsigned long INTERVAL_OLED           = 1000UL;
const unsigned long INTERVAL_KONEKSI        = 30000UL;
const unsigned long INTERVAL_OWNER_UNPAIRED = 5000UL;
const unsigned long INTERVAL_OWNER_PAIRED   = 10000UL;
const unsigned long INTERVAL_MUTE           = 2000UL;
const unsigned long INTERVAL_NTP            = 6UL * 3600UL * 1000UL;

const unsigned long TAHAN_UNPAIR_MS         = 3000UL;
const unsigned long TAHAN_RESET_WIFI_MS     = 8000UL;

const char* NAMA[3]       = {"PAGI", "SIANG", "MALAM"};
const char* KUNCI_DB[3]   = {"pagi", "siang", "malam"};
const char* KUNCI_PREF[3] = {"j0", "j1", "j2"};
const char* KUNCI_STAT[3] = {"s0", "s1", "s2"};

enum Status { MENUNGGU, ALARM, TEPAT, TERLAMBAT, TERLEWAT };
// Teks harus persis sama dengan CLAUDE.md dan aplikasi Flutter
const char* TEKS_DB[]   = {"Menunggu", "Waktunya minum", "Tepat waktu", "Terlambat", "Terlewat"};
const char* TEKS_OLED[] = {"tunggu", "MINUM!", "tepat", "telat", "lewat"};

// ---------- 3. STATUS RUNTIME ----------
long     jadwal[3]       = {7L * 3600, 12L * 3600, 19L * 3600};
Status   status[3]       = {MENUNGGU, MENUNGGU, MENUNGGU};
bool     terbukaTadi[3]  = {false, false, false};
int      hariTerakhir    = -1;
bool     buzzerDiam      = false;

char     idKotak[16]        = "MM-000000";
char     kodePairing[8]     = "000000";
bool     sudahPairing       = false;
bool     perluUnpair        = false;
bool     sedangTahanTombol  = false;
unsigned long durasiTahanTombol = 0;

// ---------- 4. OBJEK PERIPHERAL & FIREBASE ----------
RTC_DS3231 rtc;
Adafruit_SSD1306 oled(128, 64, &Wire, -1);
Preferences pref;
WiFiManager wm;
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

bool firebaseDiinisialisasi = false;
bool streamAktif            = false;
bool sinkronAwalSelesai     = false;

unsigned long tCekSemua  = 0;
unsigned long tLedBuzzer = 0;
unsigned long tTombol    = 0;
unsigned long tOled      = 0;
unsigned long tKoneksi   = 0;
unsigned long tOwner     = 0;
unsigned long tMute      = 0;
unsigned long tNtp       = 0;

// Deklarasi fungsi bantu
void hasilAksiCallback(AsyncResult &aResult);
void streamJadwalCallback(AsyncResult &aResult);
void cekOwnerCallback(AsyncResult &aResult);
void cekMuteCallback(AsyncResult &aResult);
void unpairCallback(AsyncResult &aResult);
void tampilOled();

// =====================================================================
// 5. FUNGSI BANTU WAKTU & IDENTITAS
// =====================================================================
String formatJam(long detik) {
  char b[6];
  snprintf(b, sizeof(b), "%02ld:%02ld", (detik / 3600) % 24, (detik / 60) % 60);
  return String(b);
}

String formatTanggal(const DateTime& t) {
  char b[11];
  snprintf(b, sizeof(b), "%04d-%02d-%02d", t.year(), t.month(), t.day());
  return String(b);
}

long detikDari(const DateTime& t) {
  return t.hour() * 3600L + t.minute() * 60L + t.second();
}

DateTime sekarang() {
  if (rtcAda) return rtc.now();
  return DateTime(2026, 1, 1, 0, 0, 0) + TimeSpan(millis() / 1000);
}

long kodeTanggal(const DateTime& t) {
  return t.year() * 10000L + t.month() * 100L + t.day();
}

bool waktuValid(const DateTime& t) {
  return t.year() >= 2024 && t.year() <= 2099 &&
         t.month() >= 1 && t.month() <= 12 &&
         t.day() >= 1 && t.day() <= 31 &&
         t.hour() <= 23 && t.minute() <= 59 && t.second() <= 59;
}

void simpanStatusPref(int i) {
  pref.putUChar(KUNCI_STAT[i], (uint8_t)status[i]);
}

void muatStatusHariIni() {
  DateTime now = sekarang();
  if (!waktuValid(now)) return;
  long tglKini = kodeTanggal(now);
  long tglSimpan = pref.getLong("stTgl", -1);
  hariTerakhir = now.day();

  if (tglSimpan == tglKini) {
    for (int i = 0; i < 3; i++) {
      uint8_t raw = pref.getUChar(KUNCI_STAT[i], (uint8_t)MENUNGGU);
      status[i] = (raw <= (uint8_t)TERLEWAT) ? (Status)raw : MENUNGGU;
    }
  } else {
    pref.putLong("stTgl", tglKini);
    for (int i = 0; i < 3; i++) {
      status[i] = MENUNGGU;
      simpanStatusPref(i);
    }
  }
}

String pathPerangkat() {
  return String("/devices/") + idKotak;
}

void buatIdentitasKotak() {
  uint64_t mac = ESP.getEfuseMac();
  uint32_t unik = (uint32_t)((mac >> 24) & 0xFFFFFF);
  snprintf(idKotak, sizeof(idKotak), "MM-%06lX", (unsigned long)unik);

  String tersimpan = pref.getString("pairCode", "");
  if (tersimpan.length() == 6) {
    tersimpan.toCharArray(kodePairing, sizeof(kodePairing));
  } else {
    unsigned long acak = esp_random() % 1000000UL;
    snprintf(kodePairing, sizeof(kodePairing), "%06lu", acak);
    pref.putString("pairCode", String(kodePairing));
  }
  Serial.printf("ID Kotak: %s | Kode Pairing: %s\n", idKotak, kodePairing);
}

void buatKodePairingBaru() {
  unsigned long acak = esp_random() % 1000000UL;
  snprintf(kodePairing, sizeof(kodePairing), "%06lu", acak);
  pref.putString("pairCode", String(kodePairing));
  Serial.printf("Kode pairing baru dibuat: %s\n", kodePairing);
}

// Ekstrak nilai string JSON sederhana tanpa library ArduinoJson tambahan
String ekstrakNilaiJson(const String& json, const char* kunci) {
  String pola = String("\"") + kunci + "\"";
  int posKunci = json.indexOf(pola);
  if (posKunci < 0) return "";
  int posTitikDua = json.indexOf(':', posKunci + pola.length());
  if (posTitikDua < 0) return "";
  int kutip1 = json.indexOf('"', posTitikDua + 1);
  if (kutip1 < 0) return "";
  int kutip2 = json.indexOf('"', kutip1 + 1);
  if (kutip2 < 0) return "";
  return json.substring(kutip1 + 1, kutip2);
}

// =====================================================================
// 6. KOMUNIKASI FIREBASE REALTIME DATABASE
// =====================================================================
bool firebaseSiap() {
  return WiFi.status() == WL_CONNECTED && firebaseDiinisialisasi && app.ready();
}

void kirimStatus(int i) {
  if (!firebaseSiap()) return;
  String path = pathPerangkat() + "/status/" + KUNCI_DB[i];
  Database.set<String>(clientAksi, path.c_str(), String(TEKS_DB[status[i]]), hasilAksiCallback, "setStatus");
}

void kirimSemuaStatus() {
  if (!firebaseSiap()) return;
  String json = String("{\"pagi\":\"") + TEKS_DB[status[0]] +
                "\",\"siang\":\"" + TEKS_DB[status[1]] +
                "\",\"malam\":\"" + TEKS_DB[status[2]] + "\"}";
  String path = pathPerangkat() + "/status";
  Database.update<object_t>(clientAksi, path.c_str(), object_t(json.c_str()), hasilAksiCallback, "setAllStatus");
}

void kirimRiwayat(int i, const char* hasil, const String& jamText, long selisihMenit, bool adaSelisih) {
  if (!firebaseSiap()) return;
  DateTime now = sekarang();
  String selisihJson = adaSelisih ? String(selisihMenit) : String("null");
  String payload = String("{\"sekat\":\"") + KUNCI_DB[i] +
                   "\",\"tanggal\":\"" + formatTanggal(now) +
                   "\",\"jam\":\"" + jamText +
                   "\",\"hasil\":\"" + hasil +
                   "\",\"selisih\":" + selisihJson + "}";
  String path = pathPerangkat() + "/riwayat";
  Database.push<object_t>(clientAksi, path.c_str(), object_t(payload.c_str()), hasilAksiCallback, "pushRiwayat");
}

void kirimHeartbeat() {
  if (!firebaseSiap()) return;
  DateTime now = sekarang();
  String json = String("{\"online\":true,\"lastSeen\":") + String((long)now.unixtime()) + "}";
  Database.update<object_t>(clientAksi, pathPerangkat().c_str(), object_t(json.c_str()), hasilAksiCallback, "heartbeat");
}

void kirimInfoPairing() {
  if (!firebaseSiap()) return;
  String jadwalJson = String("{\"pagi\":\"") + formatJam(jadwal[0]) +
                      "\",\"siang\":\"" + formatJam(jadwal[1]) +
                      "\",\"malam\":\"" + formatJam(jadwal[2]) + "\"}";
  String json = String("{\"pairCode\":\"") + kodePairing +
                "\",\"jadwal\":" + jadwalJson + "}";
  Database.update<object_t>(clientAksi, pathPerangkat().c_str(), object_t(json.c_str()), hasilAksiCallback, "pairInfo");
}

void cekOwner() {
  if (!firebaseSiap() || perluUnpair) return;
  String path = pathPerangkat() + "/owner";
  Database.get(clientAksi, path.c_str(), cekOwnerCallback, false, "cekOwner");
}

void kirimUnpairKeServer() {
  if (!firebaseSiap()) return;
  String json = String("{\"owner\":null,\"pairCode\":\"") + kodePairing + "\"}";
  Database.update<object_t>(clientAksi, pathPerangkat().c_str(), object_t(json.c_str()), unpairCallback, "unpairAlat");
}

void unpairCallback(AsyncResult &aResult) {
  if (aResult.isError()) {
    Serial.printf("Unpair Firebase error: %s (kode %d)\n",
                  aResult.error().message().c_str(),
                  aResult.error().code());
    return;
  }
  if (!aResult.available()) return;
  perluUnpair = false;
  pref.putBool("unpair", false);
  Serial.println("Unpair tersinkron ke Firebase");
}

void unpairDariAlat() {
  buatKodePairingBaru();
  sudahPairing = false;
  perluUnpair = true;
  pref.putBool("unpair", true);
  Serial.println("Kotak di-unpair dari tombol fisik");
  kirimUnpairKeServer();
  tampilOled();
}

bool adaAlarmBerbunyi() {
  if (buzzerDiam) return false;
  for (int i = 0; i < 3; i++) {
    if (status[i] == ALARM) return true;
  }
  return false;
}

void resetMuteRemote() {
  if (!firebaseSiap()) return;
  String path = pathPerangkat() + "/muteBuzzer";
  Database.set<bool>(clientAksi, path.c_str(), false, hasilAksiCallback, "resetMute");
}

void cekMuteRemote() {
  if (!firebaseSiap() || !adaAlarmBerbunyi()) return;
  String path = pathPerangkat() + "/muteBuzzer";
  Database.get(clientAksi, path.c_str(), cekMuteCallback, false, "cekMute");
}

void cekMuteCallback(AsyncResult &aResult) {
  if (aResult.isError() || !aResult.available()) return;
  RealtimeDatabaseResult &rtdb = aResult.to<RealtimeDatabaseResult>();
  String val = rtdb.to<String>();
  val.trim();
  val.replace("\"", "");
  if (val == "true" || val == "1") {
    buzzerDiam = true;
    Serial.println("Buzzer didiamkan dari aplikasi HP");
    resetMuteRemote();
  }
}

void mulaiStreamJadwal() {
  if (!firebaseSiap() || streamAktif) return;
  streamAktif = true;
  String path = pathPerangkat() + "/jadwal";
  Database.get(clientStream, path.c_str(), streamJadwalCallback, true, "streamJadwal");
  Serial.println("Memulai stream jadwal dari Firebase...");
}

void ubahStatus(int i, Status baru) {
  if (status[i] == baru) return;
  status[i] = baru;
  simpanStatusPref(i);
  Serial.printf("[%s] status -> %s\n", NAMA[i], TEKS_DB[baru]);
  kirimStatus(i);
}

void terapkanJadwalDariServer(int i, const String& nilai) {
  String s = nilai;
  s.trim();
  s.replace("\"", "");
  s.replace('.', ':');
  int c = s.indexOf(':');
  if (c <= 0) return;

  int h = s.substring(0, c).toInt();
  int m = s.substring(c + 1).toInt();
  if (h < 0 || h > 23 || m < 0 || m > 59) return;

  long baru = h * 3600L + m * 60L;
  if (baru != jadwal[i]) {
    jadwal[i] = baru;
    pref.putLong(KUNCI_PREF[i], baru);
    ubahStatus(i, MENUNGGU);
    Serial.printf("Jadwal %s diperbarui dari Firebase = %s\n", NAMA[i], formatJam(baru).c_str());
  }
}

void hasilAksiCallback(AsyncResult &aResult) {
  if (aResult.isError()) {
    Serial.printf("Firebase [%s] error: %s (kode %d)\n",
                  aResult.uid().c_str(),
                  aResult.error().message().c_str(),
                  aResult.error().code());
  }
}

void cekOwnerCallback(AsyncResult &aResult) {
  if (aResult.isError()) {
    Serial.printf("Cek owner error: %s\n", aResult.error().message().c_str());
    return;
  }
  if (!aResult.available()) return;

  RealtimeDatabaseResult &rtdb = aResult.to<RealtimeDatabaseResult>();
  String val = rtdb.to<String>();
  val.trim();
  val.replace("\"", "");

  if (val.length() == 0 || val == "null") {
    if (sudahPairing) {
      buatKodePairingBaru();
    }
    sudahPairing = false;
    kirimInfoPairing();
  } else {
    if (!sudahPairing) {
      Serial.printf("Kotak berhasil terhubung ke owner: %s\n", val.c_str());
    }
    sudahPairing = true;
  }
}

void streamJadwalCallback(AsyncResult &aResult) {
  if (aResult.isError()) {
    Serial.printf("Stream jadwal error: %s (kode %d)\n",
                  aResult.error().message().c_str(),
                  aResult.error().code());
    streamAktif = false;
    return;
  }
  if (!aResult.available()) return;

  RealtimeDatabaseResult &rtdb = aResult.to<RealtimeDatabaseResult>();
  if (!rtdb.isStream()) return;

  String path = rtdb.dataPath();
  String payload = rtdb.to<String>();
  Serial.printf("Stream jadwal [%s] = %s\n", path.c_str(), payload.c_str());

  if (path == "/") {
    for (int i = 0; i < 3; i++) {
      String jam = ekstrakNilaiJson(payload, KUNCI_DB[i]);
      if (jam.length() > 0) {
        terapkanJadwalDariServer(i, jam);
      }
    }
  } else {
    for (int i = 0; i < 3; i++) {
      if (path == String("/") + KUNCI_DB[i]) {
        terapkanJadwalDariServer(i, payload);
        break;
      }
    }
  }
}

void inisialisasiFirebase() {
  if (WiFi.status() != WL_CONNECTED || firebaseDiinisialisasi) return;
  firebaseDiinisialisasi = true;
  sinkronAwalSelesai = false;
  streamAktif = false;

  initializeApp(clientAksi, app, getAuth(userAuth), hasilAksiCallback, "authTask");
  app.getApp<RealtimeDatabase>(Database);
  Database.url(FIREBASE_DATABASE_URL);
  Serial.println("FirebaseApp diinisialisasi...");
}

// =====================================================================
// 7. SINKRONISASI JAM NTP & LOGIKA UTAMA ALARM
// =====================================================================
void sinkronJam() {
  if (WiFi.status() != WL_CONNECTED || !rtcAda) return;
  configTime(ZONA_WIB, 0, "pool.ntp.org", "time.google.com");
  struct tm t;
  if (!getLocalTime(&t, 3000)) {
    Serial.println("NTP gagal, memakai jam RTC");
    return;
  }
  DateTime ntp(t.tm_year + 1900, t.tm_mon + 1, t.tm_mday, t.tm_hour, t.tm_min, t.tm_sec);
  long selisih = labs((long)(ntp.unixtime() - rtc.now().unixtime()));
  if (selisih > 2) {
    rtc.adjust(ntp);
    Serial.printf("RTC disetel dari NTP (selisih %ld detik)\n", selisih);
  }
}

void cekSemua() {
  DateTime now = sekarang();
  if (!waktuValid(now)) {
    Serial.println("Peringatan: bacaan waktu RTC tidak valid, lewati siklus");
    return;
  }
  long d = detikDari(now);

  // Ganti hari (00:00 WIB): semua sekat kembali Menunggu
  if (now.day() != hariTerakhir) {
    hariTerakhir = now.day();
    pref.putLong("stTgl", kodeTanggal(now));
    for (int i = 0; i < 3; i++) {
      status[i] = MENUNGGU;
      simpanStatusPref(i);
      kirimStatus(i);
    }
  }

  for (int i = 0; i < 3; i++) {
    bool terbuka = digitalRead(PIN_REED[i]) == HIGH;  // magnet jauh = HIGH = tutup dibuka
    bool baruDibuka = terbuka && !terbukaTadi[i];
    terbukaTadi[i] = terbuka;

    long selisihDetik = d - jadwal[i];                // negatif = belum waktunya
    long selisihMenit = selisihDetik / 60L;

    char jamBuf[6];
    snprintf(jamBuf, sizeof(jamBuf), "%02d:%02d", now.hour(), now.minute());

    switch (status[i]) {
      case MENUNGGU:
        if (baruDibuka && selisihDetik >= -BATAS_AWAL && selisihDetik < 0) {
          ubahStatus(i, TEPAT);
          kirimRiwayat(i, "tepat", String(jamBuf), selisihMenit, true);
        } else if (selisihDetik >= 0 && selisihDetik < BATAS_TERLEWAT) {
          ubahStatus(i, ALARM);
          buzzerDiam = false;
          resetMuteRemote();
        }
        break;

      case ALARM:
        if (baruDibuka) {
          bool tepat = selisihDetik <= BATAS_TEPAT;
          ubahStatus(i, tepat ? TEPAT : TERLAMBAT);
          kirimRiwayat(i, tepat ? "tepat" : "terlambat", String(jamBuf), selisihMenit, true);
        } else if (selisihDetik >= BATAS_TERLEWAT || selisihDetik < 0) {
          ubahStatus(i, TERLEWAT);
          kirimRiwayat(i, "terlewat", String("-"), 0, false);
        }
        break;

      default:
        break;
    }
  }
}

void aturLedBuzzer() {
  bool kedip = (millis() / 400) % 2;
  bool adaAlarm = false;
  for (int i = 0; i < 3; i++) {
    bool nyala = (status[i] == ALARM) && kedip;
    digitalWrite(PIN_LED[i], nyala);
    if (status[i] == ALARM) adaAlarm = true;
  }
  bool bunyi = (adaAlarm && !buzzerDiam) && kedip;
  digitalWrite(PIN_BUZZER, bunyi);
}

void tampilTahanTombolOled(unsigned long durasi) {
  if (!oledAda) return;
  oled.clearDisplay();
  oled.setTextColor(SSD1306_WHITE);
  oled.setTextSize(1);
  oled.setCursor(0, 0);
  oled.println("TOMBOL DITAHAN");
  oled.drawLine(0, 10, 127, 10, SSD1306_WHITE);
  oled.setCursor(0, 16);
  if (durasi < TAHAN_UNPAIR_MS) {
    unsigned long sisaUnpair = (TAHAN_UNPAIR_MS - durasi + 999UL) / 1000UL;
    oled.printf("Tahan %lu dtk lagi:\n", sisaUnpair);
    oled.println("-> UNPAIR KOTAK");
    oled.println("");
    oled.println("Lepas = batal");
  } else {
    unsigned long sisaWifi = (TAHAN_RESET_WIFI_MS - durasi + 999UL) / 1000UL;
    oled.println("LEPAS SEKARANG:");
    oled.println("-> UNPAIR KOTAK");
    oled.println("");
    oled.printf("Tahan %lu dtk = Reset WiFi", sisaWifi);
  }
  oled.display();
}

// Tekan singkat: diamkan buzzer.
// Tahan 3-7 detik lalu lepas: unpair kotak dari pemilik saat ini (tanpa hapus WiFi).
// Tahan >= 8 detik: reset WiFi untuk buka portal MediMind-Setup.
void cekTombol() {
  static bool tadi = HIGH;
  static unsigned long mulaiTekan = 0;
  static unsigned long waktuAksi = 0;
  static unsigned long terakhirOled = 0;
  static bool sudahReset = false;

  bool kini = digitalRead(PIN_TOMBOL);
  unsigned long skrg = millis();

  if (kini == LOW && tadi == HIGH && skrg - waktuAksi > 250) {
    waktuAksi = skrg;
    mulaiTekan = skrg;
    terakhirOled = 0;
    sudahReset = false;
    sedangTahanTombol = true;
    durasiTahanTombol = 0;
    buzzerDiam = true;
    Serial.println("Tombol ditekan: buzzer diam");
  }

  if (kini == LOW && sedangTahanTombol && !sudahReset) {
    durasiTahanTombol = skrg - mulaiTekan;
    if (durasiTahanTombol >= TAHAN_RESET_WIFI_MS) {
      sudahReset = true;
      sedangTahanTombol = false;
      Serial.println("Tombol ditahan 8 detik: reset pengaturan WiFi...");
      if (oledAda) {
        oled.clearDisplay();
        oled.setTextColor(SSD1306_WHITE);
        oled.setTextSize(1);
        oled.setCursor(0, 20);
        oled.println("Reset WiFi...");
        oled.println("Buka MediMind-Setup");
        oled.display();
      }
      wm.resetSettings();
      ESP.restart();
    } else if (durasiTahanTombol >= 1500UL && (skrg - terakhirOled >= 250UL)) {
      terakhirOled = skrg;
      tampilTahanTombolOled(durasiTahanTombol);
    }
  }

  if (kini == HIGH && tadi == LOW && sedangTahanTombol) {
    unsigned long durasi = skrg - mulaiTekan;
    sedangTahanTombol = false;
    durasiTahanTombol = 0;
    if (!sudahReset && durasi >= TAHAN_UNPAIR_MS && durasi < TAHAN_RESET_WIFI_MS) {
      unpairDariAlat();
    } else {
      tampilOled();
    }
  }

  tadi = kini;
}

void tampilOled() {
  if (!oledAda || (sedangTahanTombol && durasiTahanTombol >= 1500UL)) return;
  DateTime now = sekarang();
  oled.clearDisplay();
  oled.setTextColor(SSD1306_WHITE);

  oled.setTextSize(2);
  oled.setCursor(0, 0);
  oled.printf("%02d:%02d", now.hour(), now.minute());

  oled.setTextSize(1);
  oled.setCursor(70, 0);
  oled.print(firebaseSiap() ? "online" : "offline");
  oled.setCursor(70, 9);
  oled.printf("%02d/%02d", now.day(), now.month());
  oled.drawLine(0, 18, 127, 18, SSD1306_WHITE);

  if (!sudahPairing) {
    oled.setCursor(0, 23);
    oled.println("PAIRING KOTAK");
    oled.setCursor(0, 34);
    oled.printf("ID  : %s", idKotak);
    oled.setCursor(0, 44);
    oled.printf("KODE: %s", kodePairing);
    oled.setCursor(0, 55);
    oled.print(WiFi.status() == WL_CONNECTED ? "Buka app MediMind" : "WiFi: MediMind-Setup");
  } else {
    for (int i = 0; i < 3; i++) {
      int y = 23 + i * 14;
      oled.setCursor(0, y);
      oled.printf("%-5s %s %s", NAMA[i], formatJam(jadwal[i]).c_str(), TEKS_OLED[status[i]]);
      if (status[i] == ALARM) oled.drawRect(0, y - 2, 128, 12, SSD1306_WHITE);
    }
  }

  oled.display();
}

void jagaKoneksi() {
  if (WiFi.status() != WL_CONNECTED) {
    WiFi.reconnect();
    return;
  }
  if (!firebaseDiinisialisasi) {
    inisialisasiFirebase();
    return;
  }
  if (app.ready()) {
    if (!streamAktif) {
      mulaiStreamJadwal();
    }
    kirimHeartbeat();
  }
}

void tampilPortalSetupOled(WiFiManager *myWiFiManager) {
  Serial.println("Portal WiFi aktif: MediMind-Setup (192.168.4.1)");
  if (!oledAda) return;
  oled.clearDisplay();
  oled.setTextColor(SSD1306_WHITE);
  oled.setTextSize(1);
  oled.setCursor(0, 0);
  oled.println("SETUP WIFI MEDIMIND");
  oled.drawLine(0, 10, 127, 10, SSD1306_WHITE);
  oled.setCursor(0, 16);
  oled.println("Sambung HP ke WiFi:");
  oled.println("MediMind-Setup");
  oled.println("");
  oled.println("Buka: 192.168.4.1");
  oled.printf("ID: %s", idKotak);
  oled.display();
}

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
    terbukaTadi[i] = digitalRead(PIN_REED[i]) == HIGH;
  }
  pinMode(PIN_BUZZER, OUTPUT);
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
    Serial.println("RTC DS3231 tidak terdeteksi (cek kabel I2C)");
  } else if (rtc.lostPower()) {
    rtc.adjust(DateTime(F(__DATE__), F(__TIME__)));
  }

  pref.begin("medimind", false);
  for (int i = 0; i < 3; i++) {
    jadwal[i] = pref.getLong(KUNCI_PREF[i], jadwal[i]);
  }
  buatIdentitasKotak();
  perluUnpair = pref.getBool("unpair", false);

  sslAksi.setInsecure();
  sslStream.setInsecure();

  WiFi.mode(WIFI_STA);
  wm.setAPCallback(tampilPortalSetupOled);
  wm.setConfigPortalTimeout(180);
  if (wm.autoConnect("MediMind-Setup")) {
    Serial.println("WiFi tersambung: " + WiFi.localIP().toString());
    sinkronJam();
    inisialisasiFirebase();
  } else {
    Serial.println("WiFi belum tersambung, alat tetap berjalan offline");
  }
  muatStatusHariIni();
}

void loop() {
  if (WiFi.status() == WL_CONNECTED && firebaseDiinisialisasi) {
    app.loop();
    if (app.ready() && !sinkronAwalSelesai) {
      sinkronAwalSelesai = true;
      mulaiStreamJadwal();
      kirimHeartbeat();
      kirimSemuaStatus();
      tOwner = millis() - INTERVAL_OWNER_UNPAIRED + 2000UL;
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
    cekMuteRemote();
  }
  if (skrg - tNtp >= INTERVAL_NTP) {
    tNtp = skrg;
    sinkronJam();
  }
}
