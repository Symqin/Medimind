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

// Deklarasi fungsi bantu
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

bool waktuTerpercaya() {
  return (rtcAda && !rtcPerluSinkron) || ntpSudahSinkron;
}

void matikanBuzzer() {
  digitalWrite(PIN_BUZZER, LOW);
}

void setBuzzerDiam(bool diam) {
  buzzerDiam = diam;
  pref.putBool("bzDiam", diam);
  if (diam) {
    buzzerOffTicker.detach();
    digitalWrite(PIN_BUZZER, LOW);
  }
}

void simpanStatusPref(int i) {
  pref.putUChar(KUNCI_STAT[i], (uint8_t)status[i]);
}

void muatStatusHariIni() {
  DateTime now = sekarang();
  if (!waktuValid(now) || !waktuTerpercaya()) {
    statusPulihDariFlash = false;
    return;
  }
  long tglKini = kodeTanggal(now);
  long tglSimpan = pref.getLong("stTgl", -1);
  hariTerakhir = now.day();

  if (tglSimpan == tglKini) {
    for (int i = 0; i < 3; i++) {
      uint8_t raw = pref.getUChar(KUNCI_STAT[i], (uint8_t)MENUNGGU);
      status[i] = (raw <= (uint8_t)TERLEWAT) ? (Status)raw : MENUNGGU;
    }
    buzzerDiam = pref.getBool("bzDiam", false);
    statusPulihDariFlash = true;
  } else {
    pref.putLong("stTgl", tglKini);
    for (int i = 0; i < 3; i++) {
      status[i] = MENUNGGU;
      simpanStatusPref(i);
    }
    setBuzzerDiam(false);
    statusPulihDariFlash = false;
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

Status statusDariTeks(const String& teks) {
  for (int i = 0; i <= (int)TERLEWAT; i++) {
    if (teks == TEKS_DB[i]) return (Status)i;
  }
  return MENUNGGU;
}

bool statusSudahSelesai(Status s) {
  return s == TEPAT || s == TERLAMBAT || s == TERLEWAT;
}

bool menungguSinkronBoot() {
  if (WiFi.status() != WL_CONNECTED) return false;
  if (perluUnpair) return false;
  if (statusAwalTersinkron && streamJadwalPertamaSelesai) return false;
  return (millis() - tMulaiBoot) < 15000UL;
}

void kirimStatus(int i) {
  if (!firebaseSiap()) return;
  DateTime now = sekarang();
  String json = String("{\"tanggal\":\"") + formatTanggal(now) +
                "\",\"" + KUNCI_DB[i] + "\":\"" + TEKS_DB[status[i]] + "\"}";
  String path = pathPerangkat() + "/status";
  Database.update<object_t>(clientAksi, path.c_str(), object_t(json.c_str()), hasilAksiCallback, "setStatus");
}

void kirimStatusDanMute(int i, bool muteVal) {
  (void)i;
  if (!firebaseSiap()) return;
  DateTime now = sekarang();
  String statusJson = String("{\"tanggal\":\"") + formatTanggal(now) +
                      "\",\"pagi\":\"" + TEKS_DB[status[0]] +
                      "\",\"siang\":\"" + TEKS_DB[status[1]] +
                      "\",\"malam\":\"" + TEKS_DB[status[2]] + "\"}";
  String json = String("{\"muteBuzzer\":") + (muteVal ? "true" : "false") +
                ",\"status\":" + statusJson + "}";
  AsyncResultCallback cb = muteVal ? hasilAksiCallback : resetMuteCallback;
  Database.update<object_t>(clientAksi, pathPerangkat().c_str(), object_t(json.c_str()), cb, "setStatusMute");
}

void resetMuteCallback(AsyncResult &aResult) {
  if (aResult.isError()) {
    Serial.printf("Reset mute Firebase error: %s (kode %d)\n",
                  aResult.error().message().c_str(),
                  aResult.error().code());
    return;
  }
  if (!aResult.available()) return;
  menungguResetMute = false;
  Serial.println("muteBuzzer tersinkron -> false");
}

void kirimSemuaStatus() {
  if (!firebaseSiap()) return;
  DateTime now = sekarang();
  String json = String("{\"tanggal\":\"") + formatTanggal(now) +
                "\",\"pagi\":\"" + TEKS_DB[status[0]] +
                "\",\"siang\":\"" + TEKS_DB[status[1]] +
                "\",\"malam\":\"" + TEKS_DB[status[2]] + "\"}";
  String path = pathPerangkat() + "/status";
  Database.update<object_t>(clientAksi, path.c_str(), object_t(json.c_str()), hasilAksiCallback, "setAllStatus");
}

void pulihkanStatusDariServer() {
  if (!firebaseSiap()) return;
  String path = pathPerangkat() + "/status";
  Database.get(clientAksi, path.c_str(), pulihkanStatusCallback, false, "getStatus");
}

void selesaikanPemulihanStatus() {
  if (!adaAlarmAktif()) {
    setBuzzerDiam(false);
    menungguResetMute = false;
  }
  baruMasukPemilik = false;
  statusPulihDariFlash = true;
  statusAwalTersinkron = true;
  if (perluKirimStatusSetelahPulih) {
    perluKirimStatusSetelahPulih = false;
    kirimSemuaStatus();
  }
  tampilOled();
}

void pulihkanRiwayatHariIni(int slot) {
  if (slot < 0 || slot >= 3) {
    selesaikanPemulihanStatus();
    return;
  }
  if (!firebaseSiap() || ownerUid.length() == 0 || !waktuTerpercaya()) {
    selesaikanPemulihanStatus();
    return;
  }
  DateTime now = sekarang();
  String path = String("/users/") + ownerUid + "/riwayat/" + formatTanggal(now) + "_" + KUNCI_DB[slot] + "/hasil";
  String uid = String("getRiw") + String(slot);
  Database.get(clientAksi, path.c_str(), pulihkanRiwayatCallback, false, uid.c_str());
}

void pulihkanRiwayatCallback(AsyncResult &aResult) {
  String uid = aResult.uid();
  int slot = (uid.length() >= 7) ? (uid.charAt(6) - '0') : -1;
  if (aResult.isError()) {
    Serial.printf("Pulihkan riwayat [%d] error: %s\n", slot, aResult.error().message().c_str());
    pulihkanRiwayatHariIni(slot + 1);
    return;
  }
  if (!aResult.available()) return;

  if (slot >= 0 && slot < 3) {
    RealtimeDatabaseResult &rtdb = aResult.to<RealtimeDatabaseResult>();
    String val = rtdb.to<String>();
    val.trim();
    val.replace("\"", "");
    Status dariRiw = MENUNGGU;
    bool ketemu = false;
    if (val == "tepat") {
      dariRiw = TEPAT;
      ketemu = true;
    } else if (val == "terlambat") {
      dariRiw = TERLAMBAT;
      ketemu = true;
    } else if (val == "terlewat") {
      dariRiw = TERLEWAT;
      ketemu = true;
    }
    if (ketemu && status[slot] != dariRiw) {
      status[slot] = dariRiw;
      simpanStatusPref(slot);
      perluKirimStatusSetelahPulih = true;
      Serial.printf("[%s] dipulihkan dari riwayat akun -> %s\n", NAMA[slot], TEKS_DB[dariRiw]);
    }
  }
  pulihkanRiwayatHariIni(slot + 1);
}

void pulihkanStatusCallback(AsyncResult &aResult) {
  if (aResult.isError()) {
    Serial.printf("Pulihkan status error: %s\n", aResult.error().message().c_str());
    perluKirimStatusSetelahPulih = false;
    pulihkanRiwayatHariIni(0);
    return;
  }
  if (!aResult.available()) return;

  RealtimeDatabaseResult &rtdb = aResult.to<RealtimeDatabaseResult>();
  String payload = rtdb.to<String>();
  DateTime now = sekarang();
  String tglKini = formatTanggal(now);
  String tglServer = ekstrakNilaiJson(payload, "tanggal");

  perluKirimStatusSetelahPulih = false;

  if (waktuValid(now) && tglServer == tglKini) {
    pref.putLong("stTgl", kodeTanggal(now));
    for (int i = 0; i < 3; i++) {
      Status srv = statusDariTeks(ekstrakNilaiJson(payload, KUNCI_DB[i]));
      bool lokalSelesai = statusSudahSelesai(status[i]);
      bool srvSelesai = statusSudahSelesai(srv);

      // Pertahankan status lokal hanya jika dosis selesai secara fisik saat offline
      // dan server belum mencatat status selesai tersebut.
      if (!baruMasukPemilik && lokalSelesai && !srvSelesai) {
        perluKirimStatusSetelahPulih = true;
      } else if (status[i] != srv) {
        status[i] = srv;
        simpanStatusPref(i);
        Serial.printf("[%s] dipulihkan dari Firebase -> %s\n", NAMA[i], TEKS_DB[srv]);
      }
    }
  } else if (waktuTerpercaya()) {
    // Server belum punya status untuk tanggal hari ini: dorong status hari ini dari alat.
    perluKirimStatusSetelahPulih = true;
  }

  // Lanjut verifikasi ke riwayat akun hari ini agar status selalu sinkron dengan riwayat.
  pulihkanRiwayatHariIni(0);
}

void bersihkanSlotRiwayat(int i) {
  adaRiwayatTertunda[i] = false;
  pref.putString(KUNCI_RQ_PATH[i], "");
  pref.putString(KUNCI_RQ_BODY[i], "");
  if (slotRiwayatSedangKirim == i) {
    slotRiwayatSedangKirim = -1;
  }
}

void kirimRiwayat(int i, const char* hasil, const String& jamText, long selisihMenit, bool adaSelisih) {
  if (ownerUid.length() == 0) return;
  DateTime now = sekarang();
  if (!waktuValid(now)) return;
  String tgl = formatTanggal(now);
  String selisihJson = adaSelisih ? String(selisihMenit) : String("null");
  String payload = String("{\"sekat\":\"") + KUNCI_DB[i] +
                   "\",\"tanggal\":\"" + tgl +
                   "\",\"jam\":\"" + jamText +
                   "\",\"hasil\":\"" + hasil +
                   "\",\"selisih\":" + selisihJson + "}";
  // Simpan ke antrean flash (offline-safe & tidak bertabrakan dengan kirimStatusDanMute)
  String kunciSlot = tgl + "_" + KUNCI_DB[i];
  pref.putString(KUNCI_RQ_PATH[i], kunciSlot);
  pref.putString(KUNCI_RQ_BODY[i], payload);
  adaRiwayatTertunda[i] = true;
  tRiwayatQueue = millis();
  Serial.printf("Riwayat [%s] masuk antrean sinkron (%s)\n", NAMA[i], kunciSlot.c_str());
}

void prosesAntreanRiwayat() {
  if (slotRiwayatSedangKirim >= 0) {
    if (millis() - tRiwayatMulai >= 15000UL) {
      slotRiwayatSedangKirim = -1;
    }
    return;
  }
  if (!firebaseSiap() || ownerUid.length() == 0) return;

  for (int i = 0; i < 3; i++) {
    if (!adaRiwayatTertunda[i]) continue;
    String kunciSlot = pref.getString(KUNCI_RQ_PATH[i], "");
    String payload = pref.getString(KUNCI_RQ_BODY[i], "");
    if (kunciSlot.length() == 0 || payload.length() == 0) {
      bersihkanSlotRiwayat(i);
      continue;
    }
    slotRiwayatSedangKirim = i;
    tRiwayatMulai = millis();
    String path = String("/users/") + ownerUid + "/riwayat/" + kunciSlot;
    Database.set<object_t>(clientAksi, path.c_str(), object_t(payload.c_str()), riwayatQueueCallback, "setRiwayatQ");
    return;
  }
}

void riwayatQueueCallback(AsyncResult &aResult) {
  int slot = slotRiwayatSedangKirim;
  if (aResult.isError()) {
    Serial.printf("Kirim antrean riwayat error: %s (kode %d)\n",
                  aResult.error().message().c_str(),
                  aResult.error().code());
    slotRiwayatSedangKirim = -1;
    return;
  }
  if (!aResult.available()) return;
  if (slot >= 0 && slot < 3) {
    Serial.printf("Riwayat [%s] tersinkron ke Firebase\n", NAMA[slot]);
    bersihkanSlotRiwayat(slot);
  }
  slotRiwayatSedangKirim = -1;
}

void hapusRiwayatHariIni(int i) {
  bersihkanSlotRiwayat(i);
  if (!firebaseSiap() || ownerUid.length() == 0) return;
  DateTime now = sekarang();
  if (!waktuValid(now)) return;
  String path = String("/users/") + ownerUid + "/riwayat/" + formatTanggal(now) + "_" + KUNCI_DB[i];
  Database.remove(clientAksi, path.c_str(), hasilAksiCallback, "delRiwayat");
}

void kirimHeartbeat() {
  if (!firebaseSiap()) return;
  DateTime now = sekarang();
  long epochUtc = (long)now.unixtime() - ZONA_WIB;
  String json = String("{\"online\":true,\"lastSeen\":") + String(epochUtc) + "}";
  Database.update<object_t>(clientAksi, pathPerangkat().c_str(), object_t(json.c_str()), hasilAksiCallback, "heartbeat");
}

void kirimInfoPairing() {
  if (!firebaseSiap()) return;
  String json = String("{\"pairCode\":\"") + kodePairing + "\"}";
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

void resetStatusLokalUntukUnpair() {
  for (int i = 0; i < 3; i++) {
    status[i] = MENUNGGU;
    simpanStatusPref(i);
    bersihkanSlotRiwayat(i);
    digitalWrite(PIN_LED[i], LOW);
  }
  buzzerOffTicker.detach();
  digitalWrite(PIN_BUZZER, LOW);
  setBuzzerDiam(false);
  menungguResetMute = false;
}

void unpairDariAlat() {
  buatKodePairingBaru();
  resetStatusLokalUntukUnpair();
  ownerUid = "";
  pref.putString("ownerUid", "");
  sudahPairing = false;
  perluUnpair = true;
  pref.putBool("unpair", true);
  Serial.println("Kotak di-unpair dari tombol fisik");
  kirimUnpairKeServer();
  tampilOled();
}

bool adaAlarmAktif() {
  for (int i = 0; i < 3; i++) {
    if (status[i] == ALARM) return true;
  }
  return false;
}

bool adaAlarmBerbunyi() {
  return !buzzerDiam && adaAlarmAktif();
}

void kirimMuteKeServer(bool diam) {
  if (!firebaseSiap()) return;
  String path = pathPerangkat() + "/muteBuzzer";
  Database.set<bool>(clientAksi, path.c_str(), diam, hasilAksiCallback, "setMute");
}

void cekMuteRemote() {
  if (!firebaseSiap() || !adaAlarmBerbunyi() || menungguResetMute) return;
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
    setBuzzerDiam(true);
    Serial.println("Buzzer didiamkan dari aplikasi HP");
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

void terapkanJadwalDariServer(int i, const String& nilai, bool resetStatus) {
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
    if (resetStatus) {
      ubahStatus(i, MENUNGGU);
      hapusRiwayatHariIni(i);
    }
    Serial.printf("Jadwal %s diperbarui dari Firebase = %s (reset=%d)\n",
                  NAMA[i], formatJam(baru).c_str(), resetStatus ? 1 : 0);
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
    if (sudahPairing || ownerUid.length() > 0) {
      buatKodePairingBaru();
      resetStatusLokalUntukUnpair();
    }
    ownerUid = "";
    pref.putString("ownerUid", "");
    sudahPairing = false;
    statusAwalTersinkron = true;
    kirimInfoPairing();
    tampilOled();
  } else {
    bool gantiPemilik = !sudahPairing || (ownerUid != val);
    ownerUid = val;
    if (gantiPemilik) {
      pref.putString("ownerUid", ownerUid);
      sudahPairing = true;
      baruMasukPemilik = true;
      Serial.printf("Kotak berhasil terhubung ke owner: %s\n", val.c_str());
    }
    if (gantiPemilik || !statusAwalTersinkron) {
      pulihkanStatusDariServer();
    }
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
    bool adalahPerubahanLangsung = sudahPairing && streamJadwalPertamaSelesai;
    streamJadwalPertamaSelesai = true;
    for (int i = 0; i < 3; i++) {
      String jam = ekstrakNilaiJson(payload, KUNCI_DB[i]);
      if (jam.length() > 0) {
        terapkanJadwalDariServer(i, jam, adalahPerubahanLangsung);
      }
    }
  } else {
    for (int i = 0; i < 3; i++) {
      if (path == String("/") + KUNCI_DB[i]) {
        terapkanJadwalDariServer(i, payload, sudahPairing);
        break;
      }
    }
  }
}

void inisialisasiFirebase() {
  if (WiFi.status() != WL_CONNECTED || firebaseDiinisialisasi) return;
  firebaseDiinisialisasi = true;
  sinkronAwalSelesai = false;
  streamJadwalPertamaSelesai = false;
  statusAwalTersinkron = false;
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
  bool baruSinkron = !ntpSudahSinkron || rtcPerluSinkron;
  ntpSudahSinkron = true;
  rtcPerluSinkron = false;
  if (baruSinkron || selisih > 60) {
    muatStatusHariIni();
  }
}

void cekSemua() {
  if (!sudahPairing || menungguSinkronBoot()) {
    return;
  }
  DateTime now = sekarang();
  if (!waktuValid(now) || !waktuTerpercaya()) {
    Serial.println("Peringatan: bacaan waktu RTC belum valid/sinkron, lewati siklus");
    return;
  }
  if (hariTerakhir == -1) {
    muatStatusHariIni();
    if (hariTerakhir == -1) return;
  }
  long d = detikDari(now);

  // Ganti hari (00:00 WIB): semua sekat kembali Menunggu
  if (now.day() != hariTerakhir) {
    hariTerakhir = now.day();
    pref.putLong("stTgl", kodeTanggal(now));
    for (int i = 0; i < 3; i++) {
      status[i] = MENUNGGU;
      simpanStatusPref(i);
    }
    setBuzzerDiam(false);
    menungguResetMute = false;
    kirimSemuaStatus();
    kirimMuteKeServer(false);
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
          status[i] = ALARM;
          simpanStatusPref(i);
          setBuzzerDiam(false);
          menungguResetMute = true;
          tMute = millis();
          Serial.printf("[%s] status -> %s\n", NAMA[i], TEKS_DB[ALARM]);
          kirimStatusDanMute(i, false);
        }
        break;

      case ALARM:
        if (baruDibuka) {
          bool tepat = selisihDetik <= BATAS_TEPAT;
          status[i] = tepat ? TEPAT : TERLAMBAT;
          simpanStatusPref(i);
          Serial.printf("[%s] status -> %s\n", NAMA[i], TEKS_DB[status[i]]);
          if (!adaAlarmAktif()) {
            setBuzzerDiam(false);
            menungguResetMute = false;
            kirimStatusDanMute(i, false);
          } else {
            kirimStatus(i);
          }
          kirimRiwayat(i, tepat ? "tepat" : "terlambat", String(jamBuf), selisihMenit, true);
        } else if (selisihDetik >= BATAS_TERLEWAT || selisihDetik < 0) {
          status[i] = TERLEWAT;
          simpanStatusPref(i);
          Serial.printf("[%s] status -> %s\n", NAMA[i], TEKS_DB[TERLEWAT]);
          if (!adaAlarmAktif()) {
            setBuzzerDiam(false);
            menungguResetMute = false;
            kirimStatusDanMute(i, false);
          } else {
            kirimStatus(i);
          }
          kirimRiwayat(i, "terlewat", String("-"), 0, false);
        }
        break;

      default:
        break;
    }
  }
}

void aturLedBuzzer() {
  if (!sudahPairing || menungguSinkronBoot()) {
    for (int i = 0; i < 3; i++) {
      digitalWrite(PIN_LED[i], LOW);
    }
    buzzerOffTicker.detach();
    digitalWrite(PIN_BUZZER, LOW);
    return;
  }
  unsigned long skrg = millis();
  bool kedip = (skrg / 400) % 2;
  bool adaAlarm = false;
  for (int i = 0; i < 3; i++) {
    bool nyala = (status[i] == ALARM) && kedip;
    digitalWrite(PIN_LED[i], nyala);
    if (status[i] == ALARM) adaAlarm = true;
  }

  if (!adaAlarm || buzzerDiam) {
    buzzerOffTicker.detach();
    digitalWrite(PIN_BUZZER, LOW);
  } else if (skrg - tBipTerakhir >= INTERVAL_BIP_MS) {
    tBipTerakhir = skrg;
    digitalWrite(PIN_BUZZER, HIGH);
    buzzerOffTicker.once_ms(DURASI_BIP_MS, matikanBuzzer);
  }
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
  static uint8_t stabilLowCount = 0;
  static unsigned long mulaiTekan = 0;
  static unsigned long waktuAksi = 0;
  static unsigned long terakhirOled = 0;
  static bool sudahReset = false;

  bool kini = digitalRead(PIN_TOMBOL);
  unsigned long skrg = millis();

  if (kini == LOW) {
    if (!sedangTahanTombol) {
      if (stabilLowCount < 3) stabilLowCount++;
      if (stabilLowCount >= 3 && (skrg - waktuAksi > 250)) {
        waktuAksi = skrg;
        mulaiTekan = skrg;
        terakhirOled = 0;
        sudahReset = false;
        sedangTahanTombol = true;
        durasiTahanTombol = 0;
        if (adaAlarmBerbunyi()) {
          menungguResetMute = false;
          setBuzzerDiam(true);
          kirimMuteKeServer(true);
          Serial.println("Tombol ditekan: buzzer diam (sinkron ke HP)");
        } else {
          Serial.println("Tombol ditekan");
        }
      }
    }
  } else {
    stabilLowCount = 0;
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
      if (wm.getConfigPortalActive()) {
        wm.stopConfigPortal();
      }
      wm.resetSettings();
      ESP.restart();
    } else if (durasiTahanTombol >= 1500UL && (skrg - terakhirOled >= 250UL)) {
      terakhirOled = skrg;
      tampilTahanTombolOled(durasiTahanTombol);
    }
  }

  if (kini == HIGH && sedangTahanTombol) {
    unsigned long durasi = skrg - mulaiTekan;
    sedangTahanTombol = false;
    durasiTahanTombol = 0;
    if (!sudahReset && durasi >= TAHAN_UNPAIR_MS && durasi < TAHAN_RESET_WIFI_MS) {
      unpairDariAlat();
    }
    if (wm.getConfigPortalActive()) {
      tampilPortalSetupOled(&wm);
    } else {
      tampilOled();
    }
  }
}

void tampilOled() {
  if (!oledAda || wm.getConfigPortalActive() || (sedangTahanTombol && durasiTahanTombol >= 1500UL)) return;
  DateTime now = sekarang();
  oled.clearDisplay();
  oled.setTextColor(SSD1306_WHITE);

  oled.setTextSize(2);
  oled.setCursor(0, 0);
  oled.printf("%02d:%02d", now.hour(), now.minute());

  oled.setTextSize(1);
  oled.setCursor(70, 0);
  if (firebaseSiap() && !menungguSinkronBoot()) {
    oled.print("online");
  } else if (WiFi.status() == WL_CONNECTED) {
    oled.print("sync...");
  } else {
    oled.print("no wifi");
  }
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
    if (firebaseSiap()) {
      oled.print("Buka app MediMind");
    } else if (WiFi.status() == WL_CONNECTED) {
      oled.print("Menyambung server...");
    } else {
      oled.print("No WiFi! Tahan 8s");
    }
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
  static bool wifiTersambungTadi = false;

  if (wm.getConfigPortalActive()) return;

  if (WiFi.status() != WL_CONNECTED) {
    if (wifiTersambungTadi) {
      Serial.println("WiFi terputus, mencoba sambung ulang...");
      wifiTersambungTadi = false;
    }
    WiFi.reconnect();
    return;
  }
  if (!wifiTersambungTadi) {
    wifiTersambungTadi = true;
    Serial.println("WiFi tersambung kembali: " + WiFi.localIP().toString());
    sinkronJam();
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

const char* WM_CUSTOM_HEAD = R"rawliteral(
<style>
  .mm-box{margin:14px 0;padding:12px;border-radius:8px;font-size:14px;line-height:1.45;text-align:left}
  .mm-wait{background:#FEF3C7;color:#92400E;border:1px solid #F59E0B}
  .mm-ok{background:#ECFDF5;color:#065F46;border:1px solid #10B981}
  .mm-err{background:#FEF2F2;color:#991B1B;border:1px solid #EF4444}
</style>
<script>
(function(){
  function siap(){
    if(location.pathname.indexOf('wifisave')===-1)return;
    var wrap=document.querySelector('.wrap')||document.body;
    var box=document.createElement('div');
    box.className='mm-box mm-wait';
    box.innerHTML='<b>Sedang menyambung ke WiFi...</b><br>Mohon tunggu sekitar 10 detik untuk cek status koneksi.';
    wrap.insertBefore(box,wrap.firstChild);
    setTimeout(function(){
      var xhr=new XMLHttpRequest();
      xhr.timeout=4000;
      xhr.onload=function(){
        if(xhr.status===200){
          box.className='mm-box mm-err';
          box.innerHTML='<b>Gagal tersambung ke WiFi.</b><br>Mengalihkan kembali untuk melihat detail error...';
          setTimeout(function(){location.replace('/');},1200);
        }else{
          box.className='mm-box mm-ok';
          box.innerHTML='<b>Berhasil tersambung ke WiFi!</b><br>Silakan tutup halaman ini dan buka aplikasi MediMind.';
        }
      };
      xhr.onerror=xhr.ontimeout=function(){
        box.className='mm-box mm-ok';
        box.innerHTML='<b>Berhasil tersambung ke WiFi!</b><br>Hotspot setup otomatis ditutup. Silakan kembali ke aplikasi MediMind.';
      };
      xhr.open('GET','/?t='+Date.now(),true);
      xhr.send();
    },10000);
  }
  if(document.readyState==='loading'){document.addEventListener('DOMContentLoaded',siap);}else{siap();}
})();
</script>
)rawliteral";

void tampilPortalSetupOled(WiFiManager *myWiFiManager) {
  Serial.println("Portal WiFi aktif: MediMind-Setup (192.168.4.1)");
  if (!oledAda) return;
  oled.clearDisplay();
  oled.setTextColor(SSD1306_WHITE);
  oled.setTextSize(1);
  oled.setCursor(0, 0);
  oled.println("SETUP WIFI MEDIMIND");
  oled.drawLine(0, 10, 127, 10, SSD1306_WHITE);
  oled.setCursor(0, 15);
  oled.println("WiFi: MediMind-Setup");
  oled.setCursor(0, 26);
  oled.println("IP  : 192.168.4.1");
  oled.setCursor(0, 38);
  oled.println("Batas waktu: 3 menit");
  oled.setCursor(0, 52);
  oled.printf("ID  : %s", idKotak);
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
