# MyPortfolio Mobile

[![CI](https://github.com/zulfa-rahmi/myportfolio_mobile/actions/workflows/main.yaml/badge.svg)](https://github.com/zulfa-rahmi/myportfolio_mobile/actions/workflows/main.yaml)

Aplikasi mobile portofolio pribadi yang dikembangkan menggunakan Flutter sebagai bagian dari mata kuliah Pemrograman Berbasis Platform (PBP), Fakultas Ilmu Komputer, Universitas Indonesia.

Aplikasi ini menampilkan informasi profil pemilik portofolio serta terhubung ke backend Django REST Framework untuk melihat dan menambahkan Project maupun Experience, dengan autentikasi berbasis token.

## Technologies Used
- Flutter
- Dart
- Material Design (paket standalone `material_ui`, pengganti `package:flutter/material.dart` yang sudah deprecated)
- Provider (`ApiClient` dan `AuthState` melalui `MultiProvider`)
- `http`, `json_annotation`, `json_serializable`, dan `build_runner`
- GitHub Actions (`very_good_workflows`)

## Project Structure
```text
myportfolio_mobile/
├── .github/workflows/main.yaml
├── lib/
│   ├── main.dart
│   ├── config.dart
│   ├── models/          # Project, Experience (+ *.g.dart hasil generate)
│   ├── services/        # ApiClient, AuthState
│   ├── screens/         # menu, login, list/detail/form Project dan Experience
│   └── widgets/         # LeftDrawer, ItemCard, auth_guard
├── test/
├── android/
├── ios/
├── web/
├── pubspec.yaml
└── README.md
```

## Features
- Display personal information (NPM, Name, and Class).
- Display portfolio action cards.
- Provide different background colors for each action card.
- Show interactive SnackBar messages when an action card is pressed.
- Public list and detail screens for Projects and Experiences (`GET /api/v1/projects/` dan `GET /api/v1/experiences/`).
- Token login/logout (`POST /api/v1/auth/token/`, `POST /api/v1/auth/logout/`).
- Authenticated create forms for Project and Experience (`POST`, header `Authorization: Token <key>`), with 401 handling that clears the session and asks the user to log in again.
- Authenticated delete of an Experience from its detail screen (`DELETE`).
- Parsing JSON yang aman terhadap nilai `null` dari API (misalnya `started_at`, `ended_at`, dan `thumbnail` pada Experience).
- Unit test (`MockClient`) untuk `ApiClient` dan `AuthState`, serta test untuk layar daftar Experience (loading, error + Retry, dan empty state).

## Installation and Setup
1. Make sure Flutter SDK is installed on your computer. Gunakan Flutter versi terbaru (3.47 atau lebih baru) karena proyek memakai paket `material_ui`; pada Flutter yang lebih lama, jalankan `flutter upgrade` terlebih dahulu.
2. Clone this repository:

   ```bash
   git clone https://github.com/zulfa-rahmi/myportfolio_mobile.git
   ```

3. Navigate to the project directory:

   ```bash
   cd myportfolio_mobile
   ```

4. Install project dependencies:

   ```bash
   flutter pub get
   ```

5. Generate the JSON model files (`*.g.dart`). Berkas ini tidak di-commit (ada di `.gitignore`), jadi wajib dijalankan setelah clone dan setiap kali model berubah:

   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

6. Run the Django backend (lihat bagian Backend di bawah), lalu jalankan aplikasi dengan `API_BASE_URL` yang sesuai:

   ```bash
   # Android emulator (default: http://10.0.2.2:8000, jadi flag boleh dihilangkan)
   flutter run

   # Chrome / web
   flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000

   # Perangkat fisik atau backend yang sudah di-deploy
   flutter run --dart-define=API_BASE_URL=https://zulfa-rahmi-myportofolio.pws.cs.ui.ac.id
   ```

7. Check the project for potential issues:

   ```bash
   dart format --output=none --set-exit-if-changed lib test
   flutter analyze
   flutter test
   ```

### Backend
- Repositori backend Django: <ISI_URL_REPO_BACKEND_DJANGO>
- URL API yang sudah di-deploy: https://zulfa-rahmi-myportofolio.pws.cs.ui.ac.id
- Endpoint yang dipakai aplikasi:

  | Method | Endpoint | Akses |
  | --- | --- | --- |
  | GET | `/api/v1/projects/`, `/api/v1/experiences/` | Publik |
  | POST | `/api/v1/projects/`, `/api/v1/experiences/` | Token (superuser / owner) |
  | DELETE | `/api/v1/experiences/<id>/` | Token (superuser / owner) |
  | POST | `/api/v1/auth/token/` | Login, mengembalikan token |
  | POST | `/api/v1/auth/logout/` | Token, menghapus token |

- Gambar (`thumbnail` pada Experience dan `cover_image` pada Project) tidak diunggah ke server; yang disimpan hanya **URL**-nya. Gunakan tautan langsung ke gambar (misalnya URL Raw GitHub atau direct link Imgur), bukan tautan halaman.
- Akun untuk mencoba POST dan DELETE harus superuser (pemilik portofolio). Anggota group `Editor` hanya boleh PUT/PATCH, sehingga POST/DELETE dari akun Editor mengembalikan 403.

- Catatan CORS: pada server produksi, `CORS_ALLOWED_ORIGINS` diatur lewat `.env`, sehingga Flutter Web (Chrome) yang memanggil URL PWS dapat diblokir browser. Untuk pengujian di Chrome gunakan backend lokal (`http://localhost:8000`); emulator Android, perangkat fisik, dan APK tidak terpengaruh.

### Menguji penanganan 401
Login di aplikasi, hapus token user tersebut melalui Django Admin (Auth Token > Tokens), lalu kirim formulir. Aplikasi akan menghapus sesi lokal dan membuka halaman login kembali.

### CI/CD
Workflow `.github/workflows/main.yaml` menjalankan dua job: `build` (`very_good_workflows`: format, analyze, test) dan `build_apk` (build APK release dan upload artefak `app-release-apk`). CI memakai Flutter `stable` terbaru; karena itu seluruh import `package:flutter/material.dart` telah dimigrasikan ke `package:material_ui/material_ui.dart` agar `flutter analyze` tidak gagal akibat `deprecated_member_use`.

## Tugas 7

### 1. Jelaskan apa yang dimaksud dengan widget tree pada Flutter dan bagaimana hubungan induk-anak (parent-child) bekerja antar-widget!

Widget tree adalah struktur hierarkis yang menggambarkan susunan widget dalam aplikasi Flutter. Setiap widget dapat memiliki widget lain sebagai anaknya (child), sehingga membentuk sebuah struktur bertingkat.

Widget parent bertanggung jawab mengatur bagaimana widget child ditampilkan dan disusun. Sebagai contoh, pada aplikasi ini, Scaffold menjadi parent yang memiliki AppBar dan Padding sebagai bagian dari tampilannya. Padding kemudian memiliki Column sebagai child, yang berisi beberapa widget lain seperti Row, InfoCard, dan Center.

Hubungan parent-child memungkinkan Flutter menyusun tampilan aplikasi secara modular dan terstruktur. Ketika parent mengalami perubahan, Flutter dapat membangun ulang bagian widget tree yang berkaitan.

### 2. Sebutkan semua widget yang kamu gunakan dalam proyek ini dan jelaskan fungsinya masing-masing!

Widget yang digunakan dalam proyek ini antara lain:

- MaterialApp: Menjadi root widget aplikasi dan menyediakan konfigurasi seperti tema serta halaman utama.
- Scaffold: Menyediakan struktur dasar halaman, seperti AppBar dan body.
- AppBar: Menampilkan bagian header aplikasi.
- Text: Menampilkan teks, seperti judul aplikasi, informasi profil, dan nama tombol.
- Padding: Memberikan jarak di sekitar widget.
- Column: Menyusun widget secara vertikal.
- Row: Menyusun widget secara horizontal.
- InfoCard: Widget khusus untuk menampilkan informasi profil berupa NPM, nama, dan kelas.
- Card: Menampilkan informasi dalam bentuk kartu.
- Container: Mengatur ukuran, padding, dan tata letak konten.
- SizedBox: Memberikan jarak dengan ukuran tertentu.
- Center: Memposisikan child widget di tengah.
- GridView.count: Menampilkan kumpulan ItemCard dalam bentuk grid dengan jumlah kolom yang ditentukan.
- ItemCard: Widget khusus untuk menampilkan tombol aksi portofolio.
- Material: Menyediakan latar belakang dan tampilan Material Design untuk kartu tombol.
- InkWell: Memberikan interaksi ketika kartu ditekan.
- Icon: Menampilkan ikon yang sesuai dengan masing-masing tombol.
- SnackBar: Menampilkan pesan sementara setelah pengguna menekan tombol.

Selain itu, ScaffoldMessenger digunakan untuk mengelola dan menampilkan SnackBar pada halaman aplikasi.

### 3. Apa fungsi dari widget MaterialApp? Jelaskan mengapa widget ini umumnya digunakan sebagai root widget pada aplikasi Flutter!

MaterialApp merupakan widget yang menyediakan konfigurasi dasar untuk aplikasi Flutter yang menggunakan Material Design.

Widget ini mengatur berbagai kebutuhan aplikasi, seperti tema, navigasi, title, dan halaman utama melalui properti home.

MaterialApp umumnya digunakan sebagai root widget karena menjadi dasar bagi widget-widget lain untuk memperoleh konfigurasi dan fitur Material Design yang konsisten.

Pada proyek ini, MaterialApp digunakan di dalam MyApp untuk mengatur tema aplikasi dan menampilkan MyHomePage sebagai halaman utama.

### 4. Jelaskan perbedaan antara StatelessWidget dan StatefulWidget! Kapan kita sebaiknya memilih StatelessWidget dan kapan harus menggunakan StatefulWidget?

StatelessWidget adalah widget yang tidak memiliki state internal yang dapat berubah selama widget digunakan. Tampilan widget ditentukan berdasarkan konfigurasi atau data yang diterima ketika widget dibuat.

Sebaliknya, StatefulWidget adalah widget yang memiliki state yang dapat berubah selama aplikasi berjalan. Perubahan state dapat dilakukan menggunakan setState() sehingga Flutter membangun ulang tampilan yang berkaitan.

StatelessWidget sebaiknya digunakan ketika tampilan tidak membutuhkan perubahan state internal, misalnya untuk menampilkan informasi profil atau komponen kartu.

StatefulWidget lebih tepat digunakan ketika widget membutuhkan perubahan data atau tampilan berdasarkan interaksi pengguna, seperti form input, checkbox, atau counter.

Pada proyek ini, MyHomePage, InfoCard, dan ItemCard menggunakan StatelessWidget karena komponen tersebut tidak membutuhkan perubahan state internal.

### 5. Apa itu BuildContext dan mengapa penting di Flutter? Bagaimana penggunaannya di dalam metode build?

BuildContext merupakan representasi lokasi sebuah widget dalam widget tree. BuildContext digunakan untuk mengakses informasi dan layanan yang tersedia dari widget parent dalam struktur widget tree.

BuildContext penting karena memungkinkan sebuah widget memperoleh konfigurasi atau informasi dari widget lain yang berada di atasnya.

Dalam metode build, BuildContext digunakan sebagai parameter untuk mengakses informasi tersebut.

Contohnya pada proyek ini:

```dart
Theme.of(context).colorScheme.primary
```

Kode tersebut menggunakan BuildContext untuk mengakses tema aplikasi yang disediakan oleh MaterialApp.

Contoh lainnya adalah:

```dart
ScaffoldMessenger.of(context)
```

Kode tersebut digunakan untuk memperoleh ScaffoldMessenger yang tersedia pada struktur widget tree sehingga aplikasi dapat menampilkan SnackBar.

### 6. Jelaskan konsep hot reload di Flutter dan apa perbedaannya dengan hot restart! Kapan kita tidak bisa hanya mengandalkan hot reload dan harus melakukan hot restart atau full restart?

Hot reload merupakan fitur Flutter yang memungkinkan developer melihat perubahan kode secara langsung tanpa harus menjalankan ulang seluruh aplikasi. Fitur ini mempertahankan state aplikasi yang sedang berjalan sehingga proses pengembangan menjadi lebih cepat.

Hot restart merupakan proses memulai ulang aplikasi dari awal dengan membangun ulang widget tree dan menginisialisasi kembali state aplikasi.

Perbedaannya adalah hot reload mempertahankan state yang sedang berjalan, sedangkan hot restart menghapus state sementara dan memulai aplikasi kembali dari awal.

Hot reload cocok digunakan ketika developer hanya mengubah tampilan, teks, warna, atau struktur widget tanpa mengubah proses inisialisasi aplikasi.

Hot restart diperlukan ketika perubahan berkaitan dengan inisialisasi state, variabel global, atau konfigurasi awal aplikasi yang tidak dapat diperbarui melalui hot reload.

Sementara itu, full restart diperlukan ketika perubahan melibatkan konfigurasi native, seperti perubahan pada kode Android atau iOS, yang membutuhkan proses build ulang aplikasi.

## AI Disclosure

### Tools yang Digunakan
- ChatGPT (OpenAI)

### Penggunaan AI

Saya menggunakan ChatGPT sebagai alat bantu selama pengerjaan Individual Assignment 7, terutama untuk memahami instruksi tugas, mengevaluasi implementasi Flutter yang telah dibuat pada Tutorial 08, serta mengidentifikasi perubahan yang diperlukan untuk memenuhi checklist tugas.

AI digunakan untuk membantu:
- Memahami implementasi warna latar yang berbeda pada setiap ItemCard.
- Meninjau dan memberikan saran perubahan pada model ItemHomepage dan widget ItemCard.
- Menyusun dokumentasi README.md.
- Memahami materi dan menyusun draft jawaban untuk enam pertanyaan reflektif.

### Strategi Prompting

Saya memberikan instruksi Tutorial 08, dokumen Individual Assignment 7, serta kode dari repository GitHub sebagai referensi. Selanjutnya, saya meminta ChatGPT untuk membandingkan implementasi yang sudah ada dengan persyaratan tugas dan memberikan rekomendasi perubahan kode yang diperlukan.

### Evaluasi dan Modifikasi Manual

Saran kode dan penjelasan yang diberikan oleh AI ditinjau kembali dan disesuaikan dengan struktur proyek yang sudah ada. Implementasi tetap mengacu pada materi dan pola pengerjaan Tutorial 08.

Saya bertanggung jawab untuk memahami, meninjau, menguji, dan memverifikasi seluruh implementasi akhir sebelum dikumpulkan.


## Tugas 8

### 1. Jelaskan perbedaan antara Navigator.push(), Navigator.pushReplacement(), dan Navigator.pop()! Metode apa yang digunakan untuk membuka formulir dari kartu aksi? Jelaskan juga bagaimana opsi Home di drawer membawa pengguna kembali ke halaman utama.

Navigator mengelola halaman (route) sebagai tumpukan atau stack. Perbedaan ketiga method tersebut terletak pada apa yang dilakukan terhadap route yang berada di atas stack.

- `Navigator.push()`: menambahkan route baru di atas stack. Halaman sebelumnya tetap ada di bawahnya sehingga pengguna dapat kembali.
- `Navigator.pushReplacement()`: mengganti route yang sedang tampil dengan route baru. Halaman lama dibuang dari stack.
- `Navigator.pop()`: menghapus route teratas sehingga aplikasi kembali ke route di bawahnya.

Untuk membuka formulir dari kartu aksi, proyek ini menggunakan `Navigator.push()` pada `ItemCard`:

```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const ExperienceFormPage(),
  ),
);
```

Dengan cara ini, pengguna dapat kembali ke halaman utama menggunakan tombol Back bawaan perangkat.

Opsi Home di drawer menggunakan `Navigator.pushReplacement()` ke `MyHomePage()`. Halaman formulir yang sedang tampil digantikan oleh halaman utama, sehingga pengguna langsung berada di halaman utama tanpa harus menekan tombol Back.

### 2. Bagaimana susunan Scaffold, AppBar, dan Drawer membantu menjaga struktur halaman tetap konsisten? Berikan satu contoh penggunaan warna tema portofolio di lebih dari satu halaman.

Scaffold menyediakan kerangka dasar halaman, yaitu AppBar di bagian atas, drawer di sisi kiri, dan body sebagai isi halaman. Karena setiap halaman memakai susunan yang sama, pengguna selalu menemukan navigasi di tempat yang sama.

Drawer dibuat satu kali sebagai widget `LeftDrawer` pada `lib/widgets/left_drawer.dart`, lalu dipasang pada halaman utama, formulir proyek, dan formulir pengalaman melalui properti `drawer: const LeftDrawer()`. Dengan begitu, perubahan menu cukup dilakukan di satu tempat.

Warna tema portofolio adalah indigo. Warna ini digunakan pada AppBar halaman utama (melalui `ColorScheme.fromSeed(seedColor: Colors.indigo)`), AppBar kedua halaman formulir (`backgroundColor: Colors.indigo`), header drawer, dan tombol Simpan.

### 3. Mengapa tata letak tersebut dipilih untuk formulir? Jelaskan juga peran widget pengatur jarak dan widget penggulir ketika ruang layar terbatas.

Formulir disusun menggunakan `Column` di dalam `Form` karena isian diisi secara berurutan dari atas ke bawah, yang paling natural pada layar ponsel.

Setiap field dibungkus `Padding` agar tidak saling menempel dan memiliki jarak yang konsisten. `SizedBox` atau `Padding` digunakan untuk mengatur jarak antar-elemen.

`Column` tidak dapat di-scroll secara bawaan. Karena itu, `Column` dibungkus `SingleChildScrollView` agar seluruh field dan tombol Simpan tetap dapat dijangkau pada layar sempit atau ketika papan ketik tampil. Halaman utama juga dibungkus `SingleChildScrollView` agar kisi kartu aksi tidak overflow ketika jumlah kartu bertambah.

### 4. Apa peran GlobalKey<FormState>, validator, dan validate() saat tombol Simpan ditekan? Berikan satu contoh nilai yang ditolak oleh validasi dan jelaskan mengapa memilih jenis input atau papan ketik saja belum cukup.

`GlobalKey<FormState>` dipasang pada widget `Form` agar kode di luar field, seperti tombol Simpan, dapat mengakses state form.

`validator` adalah fungsi pada setiap field yang mengembalikan pesan error apabila isian tidak sesuai aturan, atau `null` apabila isian valid.

Saat tombol Simpan ditekan, `_formKey.currentState!.validate()` menjalankan seluruh validator sekaligus, menampilkan pesan error pada field yang bermasalah, dan mengembalikan `true` hanya jika semua isian valid. Dialog ringkasan baru ditampilkan setelah itu.

Contoh nilai yang ditolak adalah isian Posisi yang hanya berisi spasi (`"   "`), karena setelah `trim()` isiannya menjadi kosong. Contoh lain adalah tautan `abc` yang ditolak karena bukan URL http/https, serta tanggal selesai yang lebih awal dari tanggal mulai.

Memilih jenis input atau papan ketik saja belum cukup karena hal tersebut hanya memengaruhi tampilan dan kenyamanan input. `TextInputType.url` tetap memperbolehkan pengguna mengetik teks apa pun, dan `showDatePicker` tidak mencegah pengguna memilih tanggal yang tidak masuk akal. Aturan data tetap harus diperiksa oleh validator.

## AI Disclosure

### Tools yang Digunakan
- ChatGPT (OpenAI)

### Penggunaan AI

Saya menggunakan ChatGPT sebagai alat bantu selama pengerjaan Individual Assignment 8, terutama untuk memahami instruksi tugas, mempelajari konsep Flutter Navigation, Layouts, Forms, and Input Elements dari Tutorial 09, serta memahami implementasi fitur formulir Pengalaman (*Experience Form*).

AI digunakan untuk membantu:
- Memahami perbedaan `Navigator.push()`, `Navigator.pushReplacement()`, dan `Navigator.pushAndRemoveUntil()`, serta pengaruhnya terhadap navigation stack.
- Memahami penggunaan widget layout seperti `SingleChildScrollView`, `Column`, `GridView`, `Padding`, dan `SizedBox`.
- Memahami implementasi formulir menggunakan `StatefulWidget`, `Form`, `GlobalKey<FormState>`, dan validator.
- Memahami perbedaan penggunaan `onChanged` dengan `setState()` dan `TextEditingController`.
- Memahami pengelolaan lifecycle widget, termasuk penggunaan `dispose()` dan pengecekan `mounted` setelah operasi asynchronous.
- Memahami penggunaan `Key` untuk mengatur ulang state Dropdown.
- Memahami konsep modularitas dan pemisahan kode ke dalam direktori `screens/` dan `widgets/`.

### Strategi Prompting

Saya memberikan dokumen Individual Assignment 8, referensi commit terakhir Tutorial 09 pada repository GitHub, serta pertanyaan spesifik mengenai implementasi dan konsep Flutter yang digunakan. Selanjutnya, saya meminta ChatGPT untuk menjelaskan fungsi setiap komponen, membandingkan beberapa pendekatan implementasi, dan memberikan contoh kode yang relevan dengan struktur proyek yang sudah ada.
Tautan: https://chatgpt.com/share/6b043ed2-e5d0-83ec-a4c2-a6db65822fc6

### Evaluasi dan Modifikasi Manual

Penjelasan dan contoh kode yang diberikan AI digunakan sebagai referensi untuk memahami konsep dan mengevaluasi implementasi secara mandiri. Saya tetap mengembangkan halaman Experience Form berdasarkan pemahaman terhadap materi Tutorial 09 dan menyesuaikannya dengan kebutuhan proyek portofolio.

Saya juga meninjau kembali setiap saran AI agar sesuai dengan struktur proyek, kebutuhan tugas, dan perilaku aplikasi yang diharapkan. Seluruh implementasi akhir menjadi tanggung jawab saya, termasuk proses pengujian, debugging, dan verifikasi menggunakan `flutter analyze`.


## Tugas 9

### Assignment 9

1. **Mengapa memakai `@JsonSerializable(fieldRename: FieldRename.snake)` dan `@JsonKey(includeToJson: false)` dibanding mengirim `Map<String, dynamic>` mentah dari widget? Satu bug yang dicegah:**

   Dengan `Map` mentah, setiap widget harus mengetik sendiri nama key (`'started_at'`, `'is_current'`, ...) dan tipe nilainya. Kesalahan ketik seperti `'startedAt'` atau `'start_at'` tidak terdeteksi compiler; server hanya membalas 400 "This field is required" saat aplikasi berjalan. Dengan kelas `Experience`, widget hanya memakai properti bertipe (`startedAt`, `isCurrent`) dan `fieldRename: FieldRename.snake` mengonversinya ke `started_at` dan `is_current` di satu tempat, yaitu kode hasil generate. Jika sebuah field diganti namanya, analyzer langsung menandai semua pemakainya.

   `@JsonKey(includeToJson: false)` dipasang pada field yang ditentukan server: `id`, `category_display`, `started_label`, `ended_label`, `star_count`, `is_starred`, dan `starred_by_names`. Field tersebut dikembalikan oleh `ExperienceSerializer` tetapi bersifat read-only, jadi tidak boleh ikut dikirim saat POST. Tanpa anotasi ini, hasil GET yang diubah kembali menjadi JSON akan ikut membawa `id` dan label turunan ke server.

   Bug nyata yang dicegah pada bagian Experience: kolom `category` di server hanya menerima kode seperti `organization` atau `part-time`, sedangkan formulir menampilkan label seperti "Organisasi". Karena model bertipe dan dropdown memetakan label ke kode, nilai yang dikirim selalu kode yang valid. Dengan `Map` mentah, label yang tidak sengaja terkirim akan ditolak server dengan `"..." is not a valid choice`. Nilai default (`@JsonKey(defaultValue: ...)`) pada field opsional juga mencegah `type 'Null' is not a subtype of type 'String'` ketika server tidak mengirim field tersebut.

2. **Mengapa Future untuk `FutureBuilder` dibuat di `initState()`, bukan di `build()`, dan mengapa `ApiClient` melempar `ApiException` dibanding mengembalikan `null`?**

   `build()` dapat dipanggil kapan saja: saat `setState`, keyboard muncul, layar diputar, atau tema berubah. Jika `getExperiences()` dipanggil di dalam `build()`, setiap rebuild membuat Future baru, sehingga request jaringan diulang, daftar kembali ke kondisi loading (berkedip), dan bisa terjadi loop tak berujung bila hasil request memicu rebuild lagi. Dengan membuat Future sekali di `initState()` dan menyimpannya di `_experiencesFuture`, `FutureBuilder` hanya mengamati Future yang sama. Request baru dibuat secara sengaja, yaitu saat tombol Retry, pull-to-refresh, atau setelah menambah/menghapus entri, dengan `setState(() => _experiencesFuture = ...)`.

   Respons non-2xx membawa informasi penting: 401 berarti token tidak valid dan perlu login ulang, 400 berisi pesan validasi per-field, 403 berarti tidak punya izin, dan 5xx berarti masalah server. Jika `ApiClient` mengembalikan `null`, semua kasus itu menjadi sama dan UI tidak dapat membedakannya. Pemanggil juga harus selalu memeriksa `null`, dan satu pemeriksaan yang terlewat menyembunyikan error secara diam-diam. `ApiException(statusCode, message)` membuat error tidak bisa diabaikan: `FutureBuilder` menerimanya sebagai `snapshot.hasError` (tampilan error + Retry), dan formulir dapat memakai `on ApiException catch` untuk menangani 401 secara khusus (hapus sesi, minta login) dan menampilkan pesan server untuk status lain.

3. **SessionAuthentication vs TokenAuthentication, dan mengapa keduanya tetap aktif:**

   `SessionAuthentication` memakai cookie `sessionid` yang disimpan dan dikirim otomatis oleh browser, serta mewajibkan token CSRF untuk method yang mengubah data (POST/PUT/DELETE). Mekanisme ini cocok untuk halaman web Django karena browser mengurus cookie, tetapi kurang cocok untuk aplikasi Flutter: aplikasi harus menyimpan cookie dan CSRF token secara manual, dan di mobile tidak ada sesi browser. `TokenAuthentication` bersifat stateless di sisi klien: aplikasi login sekali ke `/api/v1/auth/token/`, menyimpan token di `AuthState`, lalu menyertakan `Authorization: Token <key>` pada setiap request terproteksi. Header ini tidak dikirim otomatis oleh browser, sehingga tidak butuh CSRF. Token dapat dicabut dengan menghapusnya (logout menghapus token di server). Kekurangannya, token DRF bawaan tidak kedaluwarsa, sehingga harus dikirim lewat HTTPS dan dijaga ketat.

   `myportfolio_mobile` memakai token karena sifat klien-nya, sedangkan `SessionAuthentication` tetap aktif karena backend yang sama masih melayani antarmuka web (login lewat form, Django Admin, dan `experience.js` yang memakai cookie + CSRF). DRF mencoba daftar authenticator secara berurutan, sehingga satu endpoint dapat menerima token dari mobile dan sesi dari web tanpa duplikasi kode. Pada endpoint Experience, `TokenAuthentication` ditambahkan di depan `SessionAuthentication`. Sebelumnya endpoint tersebut hanya menerima sesi, sehingga POST dari aplikasi mobile ditolak walau tokennya benar.

4. **Peran job `build` dan `build_apk`, serta alasan `*.g.dart` ada di `.gitignore`:**

   Job `build` memanggil workflow `flutter_package.yml` dari `very_good_workflows`. Setelah checkout dan setup Flutter, workflow menjalankan perintah `setup` (`dart run build_runner build --delete-conflicting-outputs`) supaya `*.g.dart` tersedia, lalu `flutter pub get`, pemeriksaan format (`dart format --set-exit-if-changed`), analisis statis (`flutter analyze` dengan aturan `analysis_options.yaml`), dan seluruh test dengan laporan coverage (`*.g.dart` dikecualikan lewat `coverage_excludes`, ambang minimal 0%). Jika salah satu langkah gagal, job gagal dan pull request tidak boleh dianggap aman. Job `build_apk` baru berjalan setelah `build` lulus (`needs: build`). Job ini menyiapkan Flutter, menjalankan `pub get` dan `build_runner`, membangun `flutter build apk --release`, lalu mengunggah `app-release.apk` sebagai artefak `app-release-apk` yang dapat diunduh dari halaman run GitHub Actions.

   `*.g.dart` masuk `.gitignore` karena merupakan hasil turunan yang dapat dibuat ulang sepenuhnya dari `lib/models/*.dart`. Meng-commit-nya membuat diff berisik, memicu konflik merge pada berkas yang tidak ditulis manusia, dan membuka risiko berkas generate tidak sinkron dengan modelnya. CI tetap bisa menganalisis dan membangun aplikasi karena setiap run menghasilkan berkas itu sendiri lewat `build_runner`: pada job `build` melalui input `setup`, dan pada `build_apk` melalui langkah "Generate model files". Karena itulah `analysis_options.yaml` juga mengecualikan `**/*.g.dart` dari analisis.

   Satu hal lagi yang saya temui saat menjalankan pipeline ini: karena CI memakai Flutter `stable` terbaru, langkah Analyze sempat gagal oleh peringatan `deprecated_member_use` pada `package:flutter/material.dart`. Walaupun hanya level `info`, `flutter analyze` tetap keluar dengan exit code 1 sehingga langkah test dan job `build_apk` dilewati. Masalah ini tidak muncul di komputer lokal yang Flutter-nya lebih lama. Solusinya adalah migrasi ke `material_ui`.

## AI Disclosure

### Tools yang Digunakan
- Claude (Anthropic)

### Penggunaan AI

Saya menggunakan Claude sebagai alat bantu selama pengerjaan Individual Assignment 9, terutama untuk mengintegrasikan bagian Experience dengan endpoint DRF dan menyusun dokumentasi.

AI digunakan untuk membantu:
- Membuat model `Experience` dengan `@JsonSerializable` (termasuk `*.g.dart` awal) yang mengikuti `ExperienceSerializer`, termasuk format respons `{"pk": ..., "fields": {...}}`.
- Memperluas `ApiClient` dengan `getExperiences()`, `createExperience()`, dan `deleteExperience()`, serta `ApiException.displayMessage`.
- Membuat `ExperienceListScreen` (FutureBuilder, RefreshIndicator, loading/error/empty) dan `ExperienceDetailScreen`, serta menghubungkannya ke kartu aksi dan `LeftDrawer`.
- Melakukan refactor `ExperienceFormPage` agar memakai `ensureLoggedIn`, mengirim POST bertoken, dan menangani `ApiException`/401.
- Membuat unit test `MockClient` dan widget test, serta memperbarui `.gitignore`, `analysis_options.yaml`, dan README.
- Menyusun draft jawaban empat pertanyaan reflektif.
- Menganalisis log CI dan error runtime/test, lalu memperbaikinya: nilai `null` dari API, import `material_ui`, dan bug `setState` yang mengembalikan `Future`.

### Strategi Prompting

Saya memberikan dokumen Individual Assignment 9, isi folder `lib/` Tutorial 10, serta berkas backend (`models.py`, `serializers.py`, `views.py`, `api_views.py`, `urls.py`, `api_urls.py`), `pubspec.yaml`, workflow CI, dan README sebelumnya. Saya meminta AI memeriksa apa yang sudah ada, menentukan bagian yang masih kurang terhadap checklist, lalu mengimplementasikannya tanpa mengubah fitur Project yang sudah berjalan.
Tautan : https://claude.ai/share/f807cbef-2827-4551-aefb-8d00088bed43

### Evaluasi dan Modifikasi Manual

Saran AI tidak saya terima begitu saja. Beberapa temuan dari peninjauan kode:
- Endpoint Experience di `api_views.py` hanya memakai `SessionAuthentication`, sehingga POST dengan `Authorization: Token` akan ditolak. Saya menambahkan `TokenAuthentication` pada endpoint tersebut.
- Pada kode Project sebelumnya, penanganan 401 memanggil `AuthState.logout()` yang kembali memanggil server dengan token yang sudah tidak valid sehingga melempar `ApiException` lagi. Saya menggantinya dengan `AuthState.clearSession()` dan helper `handleUnauthorized()`.
- `project_url` pada model Django boleh `null`, tetapi model Flutter `Project` memperlakukannya sebagai `String` wajib sehingga dapat crash saat parsing. Saya memberi nilai default.
- `.gitignore` dan `analysis_options.yaml` belum mengabaikan `*.g.dart`.
- Kode awal dari AI mengasumsikan `started_at` selalu terisi sehingga seluruh daftar Experience gagal dimuat ketika API mengirim `null`. Saya melaporkan respons asli dari tab Network, lalu field tersebut dijadikan nullable.
- Fungsi `_reload()` di layar daftar memakai `setState(() => _future = future)`, yang mengembalikan `Future` dan memicu assertion sehingga tombol Retry tidak memperbarui layar. Saya menemukannya dari hasil `flutter test`, lalu mengubahnya menjadi block body.
- CI gagal pada langkah Analyze akibat deprecation `package:flutter/material.dart` di Flutter stable terbaru. Saya memigrasikan proyek ke `material_ui` dengan `dart fix --apply --code=migrate_design_widgets`, termasuk import pada berkas test.

Keterbatasan AI yang saya temui: AI tidak dapat menjalankan Flutter/Dart pada lingkungannya, sehingga `experience.g.dart` ditulis manual dan kode belum diperiksa oleh `dart format`, `flutter analyze`, maupun `flutter test`. Tiga bug di atas lolos justru karena itu. Karena itu saya menjalankan sendiri `dart run build_runner build --delete-conflicting-outputs`, `dart format`, `flutter analyze`, dan `flutter test`, lalu menguji alur end-to-end (daftar publik, login, POST, DELETE, dan skenario 401) terhadap server Django. Seluruh implementasi akhir menjadi tanggung jawab saya.
