// Bagian: waktu, status flash, identitas kotak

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

void setLewati(int i, bool nilai) {
  lewatiHariIni[i] = nilai;
  pref.putBool(KUNCI_LEWATI[i], nilai);
}

// Dipanggil saat jadwal berubah atau kotak baru dipairing: jika jam jadwal sudah lewat dari
// jam sekarang (menit sebelumnya), jadwal ini baru berlaku besok. Hari ini sekat tidak berbunyi
// dan tidak dihitung "Terlewat". Jam yang sama atau sesudahnya tetap berlaku hari ini.
void tandaiJikaJendelaLewat(int i) {
  setLewati(i, false);
  DateTime now = sekarang();
  if (!waktuValid(now) || !waktuTerpercaya()) return;
  if (detikDari(now) - jadwal[i] >= 60) {
    setLewati(i, true);
    Serial.printf("[%s] jam jadwal sudah lewat, berlaku mulai besok\n", NAMA[i]);
  }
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
      lewatiHariIni[i] = pref.getBool(KUNCI_LEWATI[i], false);
    }
    buzzerDiam = pref.getBool("bzDiam", false);
    statusPulihDariFlash = true;
  } else {
    pref.putLong("stTgl", tglKini);
    for (int i = 0; i < 3; i++) {
      status[i] = MENUNGGU;
      simpanStatusPref(i);
      setLewati(i, false);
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
