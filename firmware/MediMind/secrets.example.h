/* =====================================================================
   Salin file ini menjadi "secrets.h" di folder yang sama, lalu isi
   dengan kredensial proyek Firebase Anda.
   File "secrets.h" otomatis diabaikan oleh .gitignore.
   ===================================================================== */

#ifndef MEDIMIND_SECRETS_H
#define MEDIMIND_SECRETS_H

// Web API Key (Firebase Console -> Project Settings -> General)
#define FIREBASE_API_KEY       "ISI_WEB_API_KEY_FIREBASE"

// URL Realtime Database (tanpa garis miring di akhir)
#define FIREBASE_DATABASE_URL  "https://ISI-PROYEK-default-rtdb.asia-southeast1.firebasedatabase.app"

// Akun Email & Password khusus perangkat ESP32 (buat di Firebase Authentication)
#define FIREBASE_DEVICE_EMAIL    "perangkat@medimind.id"
#define FIREBASE_DEVICE_PASSWORD "ISI_PASSWORD_PERANGKAT"

#endif
