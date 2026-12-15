// Bagian: kirim/pulihkan status ke Firebase

// =====================================================================
// 6. KOMUNIKASI FIREBASE REALTIME DATABASE
// =====================================================================
// Helper bersama: susun JSON status 3 sekat dan kirim update ke Firebase
String jsonStatusSemua() {
  DateTime now = sekarang();
  return String("{\"tanggal\":\"") + formatTanggal(now) +
         "\",\"pagi\":\"" + TEKS_DB[status[0]] +
         "\",\"siang\":\"" + TEKS_DB[status[1]] +
         "\",\"malam\":\"" + TEKS_DB[status[2]] + "\"}";
}

void dbUpdate(const String& path, const String& json, AsyncResultCallback cb, const char* tag) {
  Database.update<object_t>(clientAksi, path.c_str(), object_t(json.c_str()), cb, tag);
}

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
  (void)i;
  // Selalu kirim seluruh 3 sekat + tanggal agar status sisa hari kemarin
  // tidak pernah ikut terbaca sebagai status tanggal hari ini.
  kirimSemuaStatus();
}

void kirimStatusDanMute(int i, bool muteVal) {
  (void)i;
  if (!firebaseSiap()) return;
  String statusJson = jsonStatusSemua();
  String json = String("{\"muteBuzzer\":") + (muteVal ? "true" : "false") +
                ",\"status\":" + statusJson + "}";
  AsyncResultCallback cb = muteVal ? hasilAksiCallback : resetMuteCallback;
  dbUpdate(pathPerangkat(), json, cb, "setStatusMute");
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
  dbUpdate(pathPerangkat() + "/status", jsonStatusSemua(), hasilAksiCallback, "setAllStatus");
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
  for (int i = 0; i < 3; i++) jadwalDiubahSaatSinkron[i] = false;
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
    if (ketemu && !jadwalDiubahSaatSinkron[slot] && status[slot] != dariRiw) {
      status[slot] = dariRiw;
      simpanStatusPref(slot);
      perluKirimStatusSetelahPulih = true;
      Serial.printf("[%s] dipulihkan dari riwayat akun -> %s\n", NAMA[slot], TEKS_DB[dariRiw]);
    } else if (!ketemu && !jadwalDiubahSaatSinkron[slot] &&
               !adaRiwayatTertunda[slot] && statusSudahSelesai(status[slot])) {
      // Status selesai tanpa entri riwayat hari ini (mis. sisa hari kemarin) -> bersihkan ke Menunggu.
      status[slot] = MENUNGGU;
      simpanStatusPref(slot);
      perluKirimStatusSetelahPulih = true;
      Serial.printf("[%s] riwayat hari ini kosong, reset status -> Menunggu\n", NAMA[slot]);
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
      // Jadwal sekat ini baru diterapkan: status lokal yang benar, kirim ke server.
      if (jadwalDiubahSaatSinkron[i]) {
        perluKirimStatusSetelahPulih = true;
        continue;
      }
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
