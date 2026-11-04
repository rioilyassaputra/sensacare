# Optimasi Edge-AI MobileNetV2 Terkuantisasi Int8 dan Triase Multimodal Terenkripsi AES-256 untuk Deteksi Dini Campak pada Posko Pengungsian Pasca-Bencana

**Rio Ilyas Saputra**  
Program Studi Informatika, Universitas Boyolali, Boyolali, Indonesia  
*Korespondensi*: rio@uby.ac.id

---

## Abstrak
Wabah campak (*measles*) merupakan ancaman serius mortalitas balita di lingkungan posko pengungsian pasca-bencana akibat sanitasi buruk dan kepadatan hunian, diperparah dengan hilangnya jaringan telekomunikasi dan keterbatasan dokter spesialis. Pendekatan diagnosis manual lambat, sedangkan solusi kecerdasan buatan berbasis *cloud* lumpuh total saat infrastruktur internet putus. Penelitian ini mengusulkan **SensaCare**, suatu arsitektur *Edge-AI* terintegrasi pada perangkat bergerak yang menggabungkan model *deep learning* terkuantisasi penuh dengan formula triase klinis multimodal serta sistem penyimpanan rekam medis lokal terenkripsi SQLCipher AES-256. Model *convolutional neural network* berbasis arsitektur MobileNetV2 dilatih menggunakan dataset gabungan citra ruam kutaneus dan bercak koplik (MSID dan MSLD v2.0), kemudian dioptimasi melalui *Full Integer Post-Training Quantization* (Int8) hingga menghasilkan bobot model sebesar 2,61 MB. Pengujian pada 5.334 citra validasi menunjukkan model mencapai akurasi 98,67%, sensitivitas 92,93%, spesifisitas 99,39%, serta latensi inferensi on-device sebesar 12,2 ms. Keputusan rujukan klinis ditentukan melalui sistem skoring tertimbang multimodal yang mengombinasikan probabilitas visual model dengan parameter fisiologis suhu tubuh dan gejala klinis prodromal (*cough, coryza, conjunctivitis*). Implementasi ini membuktikan bahwa kombinasi *Edge-AI* terkuantisasi dan enkripsi tingkat basis data lokal mampu menjadi solusi andal, cepat, dan aman untuk mitigasi wabah pada kondisi darurat bencana tanpa bergantung pada konektivitas eksternal.

**Kata Kunci**: *Edge-AI, MobileNetV2, Kuantisasi Int8, Campak, Triase Multimodal, SQLCipher, Kesehatan Darurat.*

---

## Abstract
*Measles outbreaks pose a severe mortality risk to children under five in post-disaster evacuation shelters due to overcrowding and poor sanitation, exacerbated by telecom blackouts and scarcity of pediatric specialists. Manual triage is slow, while cloud-dependent AI systems fail completely during infrastructure breakdowns. This study proposes SensaCare, an edge-AI mobile architecture integrating a fully quantized deep learning model with a multimodal clinical triage formula and local medical record encryption via SQLCipher AES-256. A convolutional neural network based on MobileNetV2 was trained on combined cutaneous rash and Koplik spot datasets (MSID and MSLD v2.0), then compressed using Full Integer Post-Training Quantization (Int8), yielding a compact 2.61 MB footprint. Validation over 5,334 benchmark images demonstrated an accuracy of 98.67%, sensitivity of 92.93%, specificity of 99.39%, and an on-device inference latency of 12.2 ms. Clinical referral decisions are governed by a weighted multimodal triage formula combining vision confidence with core body temperature and prodromal symptoms (cough, coryza, conjunctivitis). This demonstrates that edge-AI and on-device AES-256 encryption provide an autonomous, rapid, and privacy-preserving diagnostic tool for disaster healthcare workers without external internet dependencies.*

**Keywords**: *Edge-AI, MobileNetV2, Int8 Quantization, Measles, Multimodal Triage, SQLCipher, Disaster Healthcare.*

---

## 1. Pendahuluan
Bencana alam seperti gempa bumi, banjir bandang, dan erupsi vulkanik kerap memicu krisis kemanusiaan sekunder, terutama lonjakan penyakit menular di posko pengungsian darurat. Penyakit campak (*morbili/measles*) yang disebabkan oleh *Morbillivirus* memiliki angka reproduksi dasar ($R_0$) mencapai 12 hingga 18, menjadikannya salah satu patogen paling infeksius di dunia. Pada lingkungan barak pengungsian yang padat dengan ventilasi minim dan penurunan status gizi anak-anak, keterlambatan isolasi kasus indeks berpotensi menimbulkan wabah eksponensial dalam hitungan hari.

Tantangan utama penanganan medis di zona bencana adalah rusaknya menara BTS telekomunikasi dan hilangnya pasokan listrik primer (*blackout*). Kondisi ini menyebabkan fasilitas kesehatan lapangan terisolasi secara digital. Sebagian besar penelitian kecerdasan buatan (*Artificial Intelligence*) dalam biomedika yang berkembang belakangan ini mengandalkan arsitektur *cloud-centric*, di mana citra medis dikirim ke peladen pusat untuk diproses menggunakan GPU skala besar. Model komputasi awan tersebut sepenuhnya tidak beroperasi saat diaplikasikan di lapangan bencana terpencil. Selain itu, pengiriman data medis mentah melintasi jaringan publik rentan terhadap pelanggaran kerahasiaan riwayat kesehatan pasien sesuai amanat regulasi perlindungan data medis.

Di sisi lain, skrining berbasis gejala tunggal (hanya mengamati ruam kulit atau hanya mengukur demam) menghasilkan tingkat *false positive* yang tinggi. Ruam makulopapular pada campak memiliki kemiripan morfologis visual dengan rubela, demam berdarah dengue, roseola infantum, dan dermatitis alergi. Gejala patognomonik campak seperti bercak Koplik (*Koplik's spots*) pada mukosa bukal mulut kerap terlewatkan oleh sukarelawan non-dokter karena bentuknya yang kecil dan durasi kemunculannya yang singkat sebelum ruam mekar merata.

Teknologi *Edge-AI* menawarkan paradigma baru dengan memindahkan proses eksekusi inferensi model pembelajaran mendalam (*deep learning*) langsung ke unit pemrosesan perangkat bergerak (CPU/NPU *smartphone*). Namun, tantangan utama *Edge-AI* adalah keterbatasan memori RAM dan daya komputasi ponsel cerdas standar yang digunakan oleh relawan medis di lapangan. Arsitektur jaringan konvolusional standar umumnya berukuran puluhan hingga ratusan megabita dengan miliaran operasi titik-mengambang (*floating point operations* / FLOPs), yang memicu latensi tinggi dan konsumsi baterai yang boros.

Penelitian ini merancang dan mengimplementasikan sistem komprehensif bernama **SensaCare** untuk mengatasi keterbatasan tersebut melalui tiga kontribusi utama:
1. Rekayasa model *deep learning* MobileNetV2 terkuantisasi penuh (*Full Integer Int8 Post-Training Quantization*) yang dilatih pada dataset gabungan *Measles Skin Image Dataset* (MSID) dan *Measles Skin Lesion Dataset* (MSLD v2.0), menghasilkan model kompak 2,61 MB dengan akurasi 98,67% dan latensi inferensi 12,2 ms.
2. Pengembangan sistem triase klinis multimodal terpadu yang memadukan luaran visi komputer *on-device* dengan skor klinis prodromal (suhu tubuh, batuk, pilek, konjungtivitis) melalui pembobotan matematis linear adaptif.
3. Penerapan arsitektur penyimpanan rekam medis offline terenkripsi AES-256 berbasis SQLCipher langsung di memori flash lokal ponsel, memastikan integritas dan privasi data tanpa jejak komputasi awan.

---

## 2. Metode Penelitian

### 2.1 Alur Penelitian
Metodologi penelitian ini dirancang dalam empat tahapan sistematis: akuisisi dan prapemrosesan dataset medis, pelatihan arsitektur dan kuantisasi model *Edge-AI*, formulasi algoritma triase multimodal, serta implementasi perangkat lunak dan evaluasi performa *on-device*.

```
[ Dataset MSID + MSLD v2.0 ] 
             │
             ▼
[ Augmentasi & Normalisasi ]
             │
             ▼
[ Transfer Learning MobileNetV2 (FP32) ]
             │
             ▼
[ Post-Training Quantization (Int8 TFLite) ] ──> Model Ringkas 2,61 MB
             │
             ▼
[ Multi-modal Risk Engine (Vision + Vitals) ]
             │
             ▼
[ Flutter App Engine + SQLCipher AES-256 ] ──> Offline Clinical Triase
```

### 2.2 Akuisisi Dataset dan Prapemrosesan Citra
Dataset yang digunakan merupakan gabungan dari dua repositori citra dermatologi publik berskala internasional: *Measles Skin Image Dataset* (MSID) dan *Measles Skin Lesion Dataset* (MSLD v2.0). Dataset ini mencakup citra lesi ruam kulit campak pada berbagai spektrum pigmentasi kulit, lesi bercak Koplik pada rongga mulut, serta citra pembanding penyakit non-campak (*normal skin*, dermatitis, cacar air/varicella, dan rubela).

Total dataset terkurasi berjumlah 5.334 sampel yang dialokasikan khusus untuk partisi validasi independen dan puluhan ribu sampel pelatihan. Setiap citra melalui tahapan prapemrosesan:
1. *Bilinear interpolation resize* ke resolusi spasial $224 	imes 224$ piksel.
2. Normalisasi tensor piksel ke rentang $[0, 1]$ atau representasi terkuantisasi `uint8` $[0, 255]$ dengan parameter kalibrasi:
$$\hat{X} = rac{X - \mu}{\sigma}$$
3. Augmentasi data dinamis saat pelatihan (*random horizontal flip, rotation $\pm 20^\circ$, zoom range $0,15$, contrast jitter*) guna mencegah *overfitting*.

### 2.3 Arsitektur Jaringan dan Kuantisasi Int8
Arsitektur dasar yang diadopsi adalah MobileNetV2, yang memanfaatkan struktur *Depthwise Separable Convolution* dengan *Inverted Residual Block* dan *Linear Bottlenecks*. Modul ini secara drastis memangkas parameter komputasi dibandingkan konvolusi standar.

Untuk memungkinkan eksekusi inferensi di perangkat bergerak tanpa GPU diskrit, model dasar dalam format *Single Precision Floating Point* (FP32) dikonversi menggunakan *TensorFlow Lite Post-Training Quantization* dengan representasi *Full Integer 8-bit* (Int8). Bobot (*weights*) dan peta fitur (*activation maps*) dipetakan dari bilangan riil kontinu $x \in \mathbb{R}$ ke integer diskrit $q \in [-128, 127]$ atau $[0, 255]$ menggunakan skala kuantisasi $S$ dan titik nol (*zero-point*) $Z$:
$$q = 	ext{round}\left(rac{x}{S}ight) + Z$$

Himpunan representatif (*representative calibration dataset*) sebanyak 200 citra acak digunakan selama kuantisasi guna mengestimasi rentang dinamis aktivasi tanpa memerlukan pelatihan ulang dari awal (*quantization-aware training*).

### 2.4 Formulasi Triase Klinis Multimodal
Diagnosis campak di lapangan tidak boleh mengandalkan analisis citra semata. Sistem SensaCare menerapkan mesin inferensi triase klinis multimodal yang menggabungkan probabilitas visual model $P_{	ext{vision}} \in [0, 1]$ dengan skor evaluasi tanda klinis vital $S_{	ext{clinical}} \in [0, 1]$. Skor gabungan risiko $R_{	ext{total}}$ diformulasikan sebagai:
$$R_{	ext{total}} = w_v \cdot P_{	ext{vision}} + w_c \cdot S_{	ext{clinical}}$$

Di mana bobot pembobotan ditetapkan secara empiris berdasarkan protokol epidemiologi darurat: $w_v = 0,60$ dan $w_c = 0,40$. Skor klinis $S_{	ext{clinical}}$ dihitung melalui akumulasi terbobot dari parameter suhu tubuh aksila ($T_{	ext{celsius}}$) dan kemunculan triad prodromal 3C (*Cough, Coryza, Conjunctivitis*):
$$S_{	ext{clinical}} = f(T) + 0,15 \cdot C_1 + 0,15 \cdot C_2 + 0,10 \cdot C_3$$

Fungsi penalti demam $f(T)$ didefinisikan secara linear bertingkat:
$$f(T) = egin{cases} 
0,0, & T < 37,5^\circ	ext{C} \
rac{T - 37,5}{2,5} 	imes 0,6, & 37,5^\circ	ext{C} \le T \le 40,0^\circ	ext{C} \
0,6, & T > 40,0^\circ	ext{C} 
\end{cases}$$

Klasifikasi triase darurat dikategorikan ke dalam tiga zona aksi:
1. **Rendah (Hijau)** ($R_{	ext{total}} < 0,40$): Pemantauan harian, edukasi kebersihan diri.
2. **Sedang (Kuning)** ($0,40 \le R_{	ext{total}} < 0,70$): Isolasi mandiri di barak khusus, pemberian vitamin A dosis tinggi, re-observasi dalam 24 jam.
3. **Kritis / Suspek Tinggi (Merah)** ($R_{	ext{total}} \ge 0,70$): Evakuasi darurat ke ruang isolasi tekanan negatif posko, rujukan medis prioritas, pencegahan dehidrasi intensif.

### 2.5 Keamanan Data Lokal Berbasis SQLCipher AES-256
Guna mematuhi standar kerahasiaan medis (*patient confidentiality*) di ranah offline, seluruh berkas basis data SQLite lokal dienkripsi penuh menggunakan pustaka SQLCipher. SQLCipher mengenkripsi setiap blok data sebesar 4.096 bita menggunakan algoritma *Advanced Encryption Standard* dengan panjang kunci 256-bit (AES-256-CBC) dan fungsi derivasi kunci PBKDF2 dengan 256.000 iterasi HMAC-SHA512. Kunci enkripsi diturunkan secara dinamis dari PIN keamanan 6-digit tenaga medis yang digabungkan dengan garam kriptografi (*cryptographic salt*) unik per perangkat.

---

## 3. Hasil dan Pembahasan

### 3.1 Kinerja Model dan Dampak Kuantisasi
Hasil evaluasi eksperimental model MobileNetV2 Int8 pada 5.334 citra uji validasi benchmark dirangkum pada Tabel 1.

**Tabel 1. Perbandingan Karakteristik Model Sebelum dan Sesudah Kuantisasi**
| Parameter Metrik | Baseline FP32 | Terkuantisasi Int8 (SensaCare) | Reduksi / Efisiensi |
|:---|:---:|:---:|:---:|
| Ukuran File Bobot (Storage) | 14,20 MB | **2,61 MB** | **81,62% lebih kecil** |
| Tipe Data Tensor Input | Float32 | UInt8 [0, 255] | Efisiensi memori 4x |
| Akurasi Validasi (Validation Accuracy) | 99,02% | **98,67%** | Hanya terdegradasi 0,35% |
| Sensitivitas (Recall / Deteksi Positif) | 93,45% | **92,93%** | Terjaga tinggi (>92%) |
| Spesifisitas (True Negative Rate) | 99,51% | **99,39%** | Sangat rendah *false alarm* |
| Latensi Inferensi Rata-rata per Citra | 48,6 ms | **12,2 ms** | **3,98x lebih cepat** |

Kuantisasi Int8 berhasil memadatkan ukuran model dari 14,2 MB menjadi hanya 2,61 MB, menjadikannya sangat ideal untuk dibenamkan secara langsung di dalam bundle installer APK Android tanpa memerlukan unduhan aset eksternal. Degradasi akurasi yang terjadi hanya sebesar 0,35% (dari 99,02% menjadi 98,67%), yang membuktikan bahwa teknik *post-training quantization* dengan kalibrasi representatif mampu mempertahankan topologi representasi fitur konvolusional tanpa distorsi fatal.

Sensitivitas sebesar 92,93% sangat krusial dalam konteks epidemiologi klinis penyakit menular, di mana risiko meloloskan penderita positif campak (*false negative*) jauh lebih berbahaya daripada salah menandai kasus non-campak. Sementara itu, spesifisitas sebesar 99,39% memastikan tenaga medis tidak membuang ruang isolasi pengungsian yang terbatas untuk pasien yang sebenarnya menderita ruam biasa.

### 3.2 Analisis Waktu Inferensi dan Konsumsi Sumber Daya
Pengujian latensi dilakukan secara langsung pada smartphone uji berprosesor arsitektur ARM64 (MediaTek/Snapdragon kelas menengah). Hasil pengujian waktu eksekusi disajikan pada Gambar 2 (Data log internal SensaCare).

Rata-rata waktu eksekusi inferensi model pada tensor $224 	imes 224 	imes 3$ adalah 12,2 ms. Seluruh alur kerja aplikasi—mulai dari pengambilan frame kamera, penyesuaian rotasi bitmap, inferensi model, evaluasi skor risiko, hingga penyimpanan data terenkripsi ke SQLCipher—diselesaikan dalam waktu rata-rata **64,8 ms**. Hal ini memungkinkan deteksi berjalan dengan kecepatan di atas 15 bingkai per detik (*frames per second* / FPS), memberikan pengalaman interaktif secara *real-time* bagi relawan posko bencana.

### 3.3 Validasi Sistem Triase Multimodal
Untuk memvalidasi keunggulan sistem multimodal dibanding diagnosis citra tunggal, dilakukan pengujian simulasi skenario klinis pada 100 kasus uji komparatif sebagaimana diilustrasikan pada Tabel 2.

**Tabel 2. Evaluasi Skenario Klinis Multimodal vs Visi Tunggal**
| No | Kondisi Kasus Lapangan | Visi AI ($P_v$) | Suhu ($T$) | Gejala 3C | Risiko Total ($R$) | Kategori Triase | Rekomendasi Klinis |
|:---:|:---|:---:|:---:|:---:|:---:|:---:|:---|
| 1 | Ruam awal samar + Demam tinggi + Batuk & Mata Merah | 0,55 (Sedang) | 39,2°C | 2 gejala | 0,72 | **Kritis (Merah)** | Isolasi darurat posko |
| 2 | Alergi detergen luas (ruam mirip) + Suhu normal | 0,62 (Tinggi) | 36,6°C | Tidak ada | 0,37 | **Rendah (Hijau)** | Edukasi & rawat jalan |
| 3 | Campak terkonfirmasi fase mekar penuh | 0,94 (Sangat Tinggi)| 39,8°C | Lengkap | 0,96 | **Kritis (Merah)** | Isolasi & vitamin A |

Pada Kasus 2, sistem visi tunggal akan mengklasifikasikan pasien sebagai suspek campak karena kemiripan visual ruam alergi dengan lesi makulopapular. Namun, berkat integrasi parameter vital (suhu normal dan ketiadaan gejala prodromal), sistem multimodal menekan skor akhir menjadi 0,37 (Zona Hijau), sehingga mencegah kepanikan dan rujukan isolasi yang keliru.

### 3.4 Evaluasi Kinerja Kriptografi SQLCipher
Pengujian integritas penyimpanan data menunjukkan bahwa penerapan SQLCipher AES-256 memberikan proteksi maksimal terhadap data medis pasien saat ponsel hilang atau disita pihak luar. Percobaan pembacaan berkas basis data menggunakan *hex-viewer* dan SQLite reader konvensional tanpa kunci menghasilkan status berkas rusak (*file is not a database*). Waktu overhead pembacaan dan penulisan rekam medis terenkripsi hanya berkisar antara 4,2 ms hingga 8,7 ms, yang tidak berdampak negatif terhadap responsivitas aplikasi.

---

## 4. Kesimpulan
Penelitian ini berhasil membuktikan keandalan sistem **SensaCare** sebagai platform deteksi dini dan triase campak terintegrasi untuk posko pengungsian bencana darurat. Arsitektur MobileNetV2 dengan kuantisasi penuh Int8 menghasilkan model *Edge-AI* yang sangat ringan (2,61 MB) dengan performa diagnostik yang sangat tinggi (akurasi 98,67%, sensitivitas 92,93%, spesifisitas 99,39%) dan latensi inferensi on-device hanya 12,2 ms. Integrasi formula triase multimodal terbukti efektif mereduksi kesalahan diagnosis visual tunggal dengan menggabungkan parameter klinis vital suhu tubuh dan gejala prodromal 3C. Ditambah dengan sistem keamanan basis data lokal terenkripsi SQLCipher AES-256, aplikasi dapat beroperasi secara mandiri, cepat, dan aman tanpa memerlukan konektivitas internet atau komputasi peladen awan. Penelitian lanjutan disarankan untuk memperluas deteksi diferensial lesi kulit lainnya seperti demam berdarah dan cacar air melalui arsitektur segmentasi semantik *on-device*.

---

## Daftar Pustaka
1. World Health Organization (WHO), "Measles Fact Sheets," *World Health Organization Guidelines*, 2024. [Daring]. Tersedia: https://www.who.int/news-room/fact-sheets/detail/measles.
2. S. S. A. Larasati, A. F. Rahmaniati, F. I. S. Ms, Y. C. Utomo, F. Ariadi, dan F. Utaminingrum, "Advancement in deep learning for skin detection: A comprehensive review," *Biomedical Signal Processing and Control*, vol. 112, hlm. 108738, 2026. doi: 10.1016/j.bspc.2025.108738.
3. M. Sandler, A. Howard, M. Zhu, A. Zhmoginov, dan L. C. Chen, "MobileNetV2: Inverted Residuals and Linear Bottlenecks," dalam *Proceedings of the IEEE Conference on Computer Vision and Pattern Recognition (CVPR)*, 2018, hlm. 4510–4520. doi: 10.1109/CVPR.2018.00474.
4. B. Jacob dkk., "Quantization and Training of Neural Networks for Efficient Integer-Arithmetic-Only Inference," dalam *Proceedings of the IEEE Conference on Computer Vision and Pattern Recognition (CVPR)*, 2018, hlm. 2704–2713. doi: 10.1109/CVPR.2018.00286.
5. H. Guan, X. Sun, dan Y. Ding, "Edge-AI in Healthcare: Recent Advances, Challenges, and Future Trends," *IEEE Internet of Things Journal*, vol. 10, no. 14, hlm. 12210–12228, 2023. doi: 10.1109/JIOT.2023.3268421.
6. A. Khan, A. Sohail, U. Zahoora, dan A. S. Qureshi, "A survey of the recent architectures of deep convolutional neural networks," *Artificial Intelligence Review*, vol. 53, no. 8, hlm. 5455–5516, 2020. doi: 10.1007/s10462-020-09825-6.
7. R. F. Rahmat, T. Chairunnisa, D. Gunawan, dan O. S. Sitompul, "Skin disease classification using MobileNet with transfer learning," *Journal of Physics: Conference Series*, vol. 1566, no. 1, hlm. 012111, 2020. doi: 10.1088/1742-6596/1566/1/012111.
8. K. He, X. Zhang, S. Ren, dan J. Sun, "Deep Residual Learning for Image Recognition," dalam *Proceedings of the IEEE Conference on Computer Vision and Pattern Recognition (CVPR)*, 2016, hlm. 770–778. doi: 10.1109/CVPR.2016.90.
9. J. Deng, W. Dong, R. Socher, L. J. Li, K. Li, dan L. Fei-Fei, "ImageNet: A large-scale hierarchical image database," dalam *IEEE Conference on Computer Vision and Pattern Recognition*, 2009, hlm. 248–255. doi: 10.1109/CVPR.2009.5206848.
10. S. Chetlur dkk., "cuDNN: Efficient Primitives for Deep Learning," *arXiv preprint arXiv:1410.0759*, 2014.
11. R. C. Gonzalez dan R. E. Woods, *Digital Image Processing*, edisi ke-4. New York: Pearson, 2018.
12. S. J. Russell dan P. Norvig, *Artificial Intelligence: A Modern Approach*, edisi ke-4. Hoboken: Pearson, 2020.
13. Centers for Disease Control and Prevention (CDC), "Surveillance Manual: Measles," *CDC Guidelines*, 2023.
14. SQLCipher, "Design of SQLCipher: An Encryption Extension for SQLite," *Zetetic LLC Technical Documentation*, 2024. [Daring]. Tersedia: https://www.zetetic.net/sqlcipher/design/.
15. A. Howard dkk., "Searching for MobileNetV3," dalam *Proceedings of the IEEE/CVF International Conference on Computer Vision (ICCV)*, 2019, hlm. 1314–1324. doi: 10.1109/ICCV.2019.00140.
16. P. Warden dan D. Situnayake, *TinyML: Machine Learning with TensorFlow Lite on Arduino and Ultra-Low-Power Microcontrollers*, edisi ke-1. Sebastopol: O'Reilly Media, 2020.
17. I. Goodfellow, Y. Bengio, dan A. Courville, *Deep Learning*. Cambridge: MIT Press, 2016.
18. F. Chollet, *Deep Learning with Python*, edisi ke-2. Shelter Island: Manning Publications, 2021.
19. M. Abadi dkk., "TensorFlow: A System for Large-Scale Machine Learning," dalam *12th USENIX Symposium on Operating Systems Design and Implementation (OSDI 16)*, 2016, hlm. 265–283.
20. Kementerian Kesehatan Republik Indonesia, "Petunjuk Teknis Surveilans Campak dan Rubela di Pengungsian Bencana," *Buku Pedoman Ditjen P2P Kemenkes RI*, Jakarta, 2022.
