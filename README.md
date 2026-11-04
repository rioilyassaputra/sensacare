# Sensacare — Humanitarian Edge-AI Measles Triage

**Aplikasi Mobile Deteksi Dini Campak Berbasis Edge-AI dan Triase Multimodal untuk Lokasi Pengungsian Pasca-Bencana**
*FIT Competition 2026 — Universitas Boyolali*

---

## Ringkasan Inovasi

1. **Deteksi Citra Ruam Kulit Berbasis Edge-AI (MobileNetV2 Int8 TFLite)**
   - Inferensi **100% offline** di perangkat Android menggunakan `IsolateInterpreter` (`< 50 ms`).
   - Dilatih pada gabungan dataset klinis **MSID** & **MSLD v2.0** (26.675 citra):
     - **Validation Accuracy (Int8):** `98.67%`
     - **Sensitivity (Recall Campak):** `92.93%`
     - **Specificity (Non-Campak):** `99.39%`
     - **Ukuran Model:** `2.61 MB` (`assets/models/measles_int8.tflite`)
2. **Standarisasi Pencahayaan Kamera (*Auto-Torch*) & Pemandu Visual**
   - Mengaktifkan *LED flash* secara konstan (`FlashMode.torch`) saat memotret kulit untuk menstabilkan warna makulopapular di tenda pengungsian yang minim cahaya.
3. **Mesin Skoring Risiko Multimodal**
   $$R = (0{,}6 \times T_{\text{score}}) + (0{,}4 \times C_{\text{measles}})$$
   - **Hijau (`Aman`, $R < 0{,}30$):** Observasi berkala & edukasi nutrisi.
   - **Kuning (`Waspada`, $0{,}30 \le R \le 0{,}70$):** Karantina tenda terpisah & evaluasi ulang 24 jam.
   - **Merah (`Kritis`, $R > 0{,}70$):** **ISOLASI SEGERA**, pemberian Vitamin A dosis WHO, & rujukan darurat 119.
4. **Offline-First & Keamanan Setara Medis**
   - Penyimpanan lokal terenkripsi penuh dengan **SQLCipher AES-256** (kunci diturunkan dari PIN 6-digit via **PBKDF2-HMAC-SHA256 100.000 iterasi** + proteksi *auto-wipe* setelah 5× gagal).
   - Sinkronisasi latar belakang otomatis (*store-and-forward*) hanya mengirimkan UUID anonim, skor, dan koordinat GPS ketika sinyal tersedia.

---

## Struktur Proyek

```text
sensacare/
├── app/                          # Aplikasi Flutter (Android APK)
│   ├── assets/
│   │   ├── fonts/                # Plus Jakarta Sans (bundled offline)
│   │   └── models/               # measles_int8.tflite (2.61 MB) & labels.txt
│   └── lib/
│       ├── core/                 # Formula risiko multimodal & enkripsi PBKDF2/Keystore
│       ├── data/                 # SQLCipher AES-256 database & model Screening
│       ├── services/             # TFLite IsolateInterpreter & background cloud sync
│       └── ui/                   # 15 layar lengkap (Auth, Home, Scan, History, Analytics, SOP, Settings)
└── ml/                           # Pipeline Machine Learning
    ├── sensacare_train.ipynb     # Notebook Google Colab (MSID + MSLD v2.0 -> TFLite Int8)
    ├── train.py                  # CLI training & quantization script
    └── metrics.json              # Metrik evaluasi model TFLite Int8
```

---

## Cara Menjalankan & Build APK

```bash
cd app
flutter pub get
flutter test
flutter build apk --release
```
File APK hasil build tersedia di `app/build/app/outputs/flutter-apk/app-release.apk`.
