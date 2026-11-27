# sonlokma — Gün Sonu Flutter uygulaması

Önce `docs/flutter-mimari.md` oku (klasör yapısı, yeni ekran kuralı, tema, mock/gerçek geçişi, komutlar).

- Tasarım BİREBİR: `/Applications/httpdocs/araştırma/hackathon/tasarim/mobil-ekranlar.html` (büyük; grep/offset ile oku).
- Şartname: `/Applications/httpdocs/sonlokma-backend/docs/ekran-sartnamesi.md`; API: `.../docs/api-sozlesmesi.md`.
- Ekran dosyası = ekran kodu: `lib/features/<feature>/presentation/screens/m4_ilan_detay_screen.dart` → `M4IlanDetayScreen`.
  Yer tutucuyu aynı ad ve yolla doldur; rota `core/router/` altında zaten tanımlı.
- Renk/yazı/ölçü yalnız `core/theme` tokenlarından; ortak bileşen `core/widgets/widgets.dart`. Metinler şartnameyle aynı.
- Repository yöntemi eklerken API + mock ikisini de yaz. Ekran provider izler; hata `ApiException`.
- Bitirmeden: `flutter analyze` temiz, `flutter test` yeşil, mock modda emülatörde (`Pixel_9_API_36`) dene.
- Çalıştır: `flutter run --dart-define=MOCK=true` · gerçek: `--dart-define=API_BASE=http://10.0.2.2:8000`.
- Backend reposuna (`sonlokma-backend`) yazma; uyuşmazlığı raporla.
