// Bagian: antrean riwayat offline-first

void bersihkanSlotRiwayat(int i) {
  adaRiwayatTertunda[i] = false;
  pref.putString(KUNCI_RQ_PATH[i], "");
  pref.putString(KUNCI_RQ_BODY[i], "");
  if (slotRiwayatSedangKirim == i) {
    slotRiwayatSedangKirim = -1;
  }
}

// waktu: tanggal riwayat (biasanya sekarang; kemarin untuk alarm yang terpotong pukul 00:00)
void kirimRiwayat(int i, const char* hasil, const String& jamText, long selisihMenit, bool adaSelisih,
                  const DateTime& waktu) {
  if (ownerUid.length() == 0) return;
  if (!waktuValid(waktu)) return;
  String tgl = formatTanggal(waktu);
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

// Menghapus riwayat hari ini untuk sekat i (jam sekat diubah dan berlaku hari ini).
void hapusRiwayatHariIni(int i) {
  bersihkanSlotRiwayat(i);
  if (!firebaseSiap() || ownerUid.length() == 0) return;
  DateTime now = sekarang();
  if (!waktuValid(now)) return;
  String path = String("/users/") + ownerUid + "/riwayat/" + formatTanggal(now) + "_" + KUNCI_DB[i];
  Database.remove(clientAksi, path.c_str(), hasilAksiCallback, "delRiwayat");
}
