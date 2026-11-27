# sonlokma (Son Dilim) — Flutter uygulaması

Müşteri + esnaf rolü olan mobil uygulama (Android hedefli). Backend ve dokümanlar: sonlokma-backend reposu.

```bash
flutter pub get
flutter run --dart-define=MOCK=true                       # backend'siz
flutter run --dart-define=API_BASE=http://10.0.2.2:8000   # yerel backend (emülatör)
```

Mimari, klasör yapısı ve ekran ekleme kuralı: [docs/flutter-mimari.md](docs/flutter-mimari.md).
