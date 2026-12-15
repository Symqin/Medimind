// Bagian: tombol, OLED, koneksi WiFi, portal setup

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
