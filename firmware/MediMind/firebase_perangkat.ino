// Bagian: heartbeat, pairing, owner, mute, stream jadwal, init Firebase

void kirimHeartbeat() {
  if (!firebaseSiap()) return;
  DateTime now = sekarang();
  long epochUtc = (long)now.unixtime() - ZONA_WIB;
  String json = String("{\"online\":true,\"lastSeen\":") + String(epochUtc) + "}";
  dbUpdate(pathPerangkat(), json, hasilAksiCallback, "heartbeat");
}

void kirimInfoPairing() {
  if (!firebaseSiap()) return;
  String json = String("{\"claimCode\":null,\"pairCode\":\"") + kodePairing + "\"}";
  dbUpdate(pathPerangkat(), json, hasilAksiCallback, "pairInfo");
}

void cekOwner() {
  if (!firebaseSiap() || perluUnpair) return;
  String path = pathPerangkat() + "/owner";
  Database.get(clientAksi, path.c_str(), cekOwnerCallback, false, "cekOwner");
}

void kirimUnpairKeServer() {
  if (!firebaseSiap()) return;
  String json = String("{\"owner\":null,\"claimCode\":null,\"pairCode\":\"") + kodePairing + "\"}";
  dbUpdate(pathPerangkat(), json, unpairCallback, "unpairAlat");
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
    setLewati(i, false);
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
    // Jam baru sama dengan/setelah jam sekarang: berlaku hari ini. Status kembali Menunggu dan
    // riwayat hari ini sekat ini dihapus (juga jika sudah tercatat).
    // Jam baru sudah lewat: berlaku besok (tandaiJikaJendelaLewat). Hasil hari ini tetap disimpan;
    // sekat yang belum punya hasil kembali Menunggu tanpa alarm.
    if (resetStatus) {
      DateTime now = sekarang();
      bool waktuOk = waktuValid(now) && waktuTerpercaya();
      bool berlakuHariIni = !waktuOk || detikDari(now) - baru < 60;
      if (berlakuHariIni) {
        ubahStatus(i, MENUNGGU);
        hapusRiwayatHariIni(i);
      } else if (status[i] == MENUNGGU || status[i] == ALARM) {
        ubahStatus(i, MENUNGGU);
      }
      if (!statusAwalTersinkron) jadwalDiubahSaatSinkron[i] = true;
    }
    tandaiJikaJendelaLewat(i);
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
      for (int i = 0; i < 3; i++) {
        tandaiJikaJendelaLewat(i);
      }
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
    // Jadwal yang diubah saat kotak mati/offline juga diterapkan dengan aturan yang sama.
    // Jika jadwal di flash sama dengan server, terapkanJadwalDariServer tidak mengubah apa pun.
    bool adalahPerubahanLangsung = sudahPairing;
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
