// Bagian: NTP/RTC, logika alarm, LED dan buzzer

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
    // Alarm yang belum dibuka saat lewat 00:00 (jadwal di atas 23:30) dicatat terlewat untuk kemarin
    DateTime kemarin = now - TimeSpan(1, 0, 0, 0);
    for (int i = 0; i < 3; i++) {
      if (status[i] == ALARM) {
        Serial.printf("[%s] alarm terpotong pukul 00:00 -> %s (kemarin)\n", NAMA[i], TEKS_DB[TERLEWAT]);
        kirimRiwayat(i, "terlewat", String("-"), 0, false, kemarin);
      }
    }
    hariTerakhir = now.day();
    pref.putLong("stTgl", kodeTanggal(now));
    for (int i = 0; i < 3; i++) {
      status[i] = MENUNGGU;
      simpanStatusPref(i);
      setLewati(i, false);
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
          kirimRiwayat(i, "tepat", String(jamBuf), selisihMenit, true, now);
        } else if (selisihDetik >= 0 && selisihDetik < BATAS_TERLEWAT && !lewatiHariIni[i]) {
          status[i] = ALARM;
          simpanStatusPref(i);
          setBuzzerDiam(false);
          menungguResetMute = true;
          tMute = millis();
          Serial.printf("[%s] status -> %s\n", NAMA[i], TEKS_DB[ALARM]);
          kirimStatusDanMute(i, false);
        } else if (selisihDetik >= BATAS_TERLEWAT && !lewatiHariIni[i]) {
          // Jendela minum lewat tanpa alarm (mis. kotak mati/listrik padam saat jam minum)
          ubahStatus(i, TERLEWAT);
          kirimRiwayat(i, "terlewat", String("-"), 0, false, now);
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
          kirimRiwayat(i, tepat ? "tepat" : "terlambat", String(jamBuf), selisihMenit, true, now);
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
          kirimRiwayat(i, "terlewat", String("-"), 0, false, now);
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
