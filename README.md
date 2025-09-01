# Keuangan - Aplikasi Catatan Pengeluaran

Aplikasi Flutter untuk mencatat dan mengelola pengeluaran dengan backend Google Apps Script.

## Versi Flutter

Proyek ini menggunakan **Flutter 3.32.1** (dikonfigurasi melalui FVM di `.fvmrc`)

## Struktur Proyek

```
keuangan/
├── backend/           # Google Apps Script backend
│   └── backend.js     # API CRUD untuk Google Sheets
├── secrets/           # File konfigurasi (tidak di-commit)
│   └── config.json    # Konfigurasi API dan environment
├── .vscode/
│   └── launch.json    # Konfigurasi debug VS Code
└── lib/               # Source code Flutter
```

## Setup Backend Google Apps Script

### 1. Membuat Google Apps Script Project

1. Buka [Google Apps Script](https://script.google.com/)
2. Klik "New Project"
3. Copy kode dari `backend/backend.js` ke dalam project
4. Buat Google Sheets dengan nama "Catatan Pengeluaran"
5. Setup kolom header di row 1:
   - A1: Bulan/Tahun
   - B1: Tanggal
   - C1: Keterangan
   - D1: Jenis
   - E1: Jumlah

### 2. Deploy sebagai Web App

1. Di Apps Script, klik "Deploy" > "New deployment"
2. Pilih type: "Web app"
3. Execute as: "Me"
4. Who has access: "Anyone" (atau sesuai kebutuhan)
5. Copy URL deployment untuk digunakan di config.json

### 3. Fitur Backend

Backend menyediakan REST API dengan endpoint:
- `GET /api/expenses` - Ambil semua pengeluaran
- `GET /api/expenses/:id` - Ambil pengeluaran berdasarkan ID
- `GET /api/expenses/byMonth/:monthYear` - Filter berdasarkan bulan/tahun
- `POST /api/expenses` - Buat pengeluaran baru
- `PUT /api/expenses/:id` - Update pengeluaran
- `DELETE /api/expenses/:id` - Hapus pengeluaran

Lihat detail implementasi di `backend/backend.js`

## Konfigurasi

### Membuat config.json

Buat file `secrets/config.json` dengan struktur berikut:

```json
{
    "USERNAME": "<username login>",
    "PASSWORD": "<password login>",
    "API_URL": "<API dari Google Apps Script>"
}
```

**Catatan:** File ini tidak di-commit ke repository untuk keamanan.

## Development

### Prerequisites

- Flutter 3.32.1 (gunakan FVM: `fvm use 3.32.1`)
- Dart SDK
- VS Code dengan Flutter extension

### Menjalankan Aplikasi

```bash
# Install dependencies
flutter pub get

# Jalankan di development mode
flutter run --dart-define-from-file secrets/config.json

# Atau gunakan VS Code debug configuration
# Tekan F5 atau gunakan "Run and Debug" panel
```

### Debug Configuration

Konfigurasi debug VS Code sudah diatur di `.vscode/launch.json` untuk:
- Load konfigurasi dari `secrets/config.json`
- Enable hot reload untuk web
- Setup environment variables

## Deployment ke Firebase

### 1. Setup Firebase Project

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login ke Firebase
firebase login

# Initialize Firebase di project
firebase init hosting
```

### 2. Konfigurasi Firebase

Pilih konfigurasi berikut saat setup:
- Public directory: `build/web`
- Single-page app: `Yes`
- Automatic builds: `No` (opsional)

### 3. Build dan Deploy

```bash
# Build untuk production
flutter build web --dart-define-from-file secrets/config.json --release

# Deploy ke Firebase
firebase deploy
```

## Dependencies Utama

- `http: ^1.4.0` - HTTP client untuk API calls
- `get: ^4.7.2` - State management dan routing
- `shared_preferences: ^2.3.3` - Local storage
- `flutter_form_builder: ^10.0.1` - Form handling
- `cached_network_image: ^3.4.1` - Image caching
- `intl: ^0.20.2` - Internationalization

## Fitur Aplikasi

- ✅ CRUD pengeluaran
- ✅ Filter berdasarkan bulan/tahun
- ✅ Caching untuk performa
- ✅ Responsive design
- ✅ PWA support
- ✅ Offline mode (dengan local storage)
- ✅ Dark theme support

## Troubleshooting

### Error: Config file not found
```bash
# Pastikan file config.json ada di folder secrets/
ls secrets/config.json
```

### Error: CORS di Apps Script
- Pastikan deployment Apps Script sudah benar
- Check "Who has access" setting di deployment

### Build error di web
```bash
# Clear build cache
flutter clean
flutter pub get
flutter build web --release
```

## Contributing

1. Fork repository
2. Buat feature branch
3. Commit changes
4. Push ke branch
5. Create Pull Request

## License

MIT License - lihat file LICENSE untuk detail.
