# BotanicAI — Flutter frontend (starter)

Yapay zeka destekli bitki bakim asistani mobil uygulamasinin Flutter/Dart on yuzu.
**API Sozlesmesi Rehberi'ne (docs/openapi.yaml) birebir uyar**; entegrasyon
yapacak backend ekibi icin surpriz icermez.

## Calistirma

```bash
flutter pub get
# Gercek backend:
flutter run --dart-define=API_BASE_URL=http://localhost:8000/api/v1
# Mock sunucu (Prism):
prism mock docs/openapi.yaml -p 4010
flutter run --dart-define=API_BASE_URL=http://localhost:4010/api/v1
```

Android emulatorden backend'e baglanirken `localhost` yerine `10.0.2.2` kullan.

## Sozlesme uyumlulugu (kritik noktalar)

| Kural | Nerede uygulandi |
|---|---|
| Alan adlari snake_case, sozlesmeden alindi (tahmin yok) | Tum modeller `lib/models/` |
| Tarih/saat ISO 8601 UTC | `api_client`, care-logs `performed_at` |
| Analiz 202 doner, hemen sonuc beklenmez | `analysis_repository.waitForResult` (2 sn x 30 = 60 sn) |
| 401 -> refresh token ile sessiz yenileme, tekrar istek | `api_client.refreshAccessToken` (es zamanli istekler tek refresh) |
| Standart hata formati `error.code/message/fields` | `api_exception.dart`; `code`'a gore davranilir |
| Fotograf multipart/form-data, 10 MB istemci kontrolu | `photo_screen.dart`, `analysis_repository.start` |
| Kullanici yalniz kendi verisine erisir (baskasinin bitkisi 404) | Ekstra islem gerekmez; 404 standart hatayla gosterilir |
| Bos liste durumu | `library_screen` bos durumu tasarli |
| Tekelleme: Bitki ancak "Takibe Ekle" ile olusur (BR-03) | `analysis_screen` -> `POST /plants` |

## Ekran -> endpoint eslesmesi

- Giris/Kayit -> `POST /auth/login`, `/auth/register`
- Ortam bilgisi -> `POST /environments`
- Foto/Analiz -> `POST /analyses` -> `GET /analyses/{id}` (polling)
- Takibe ekle -> `POST /plants`
- Kitaplik -> `GET /plants?search=&page=&limit=`
- Detay -> `GET /plants/{id}` (Bilgi/Bakim/Takvim sekmeleri tek yanit)
- Suladim -> `POST /plants/{id}/care-logs` (yanittaki `next_due_date` hemen gosterilir)
- Profil -> `GET/PATCH /me/settings`

## Sozlesmeyi netlestirme gereken acik noktalar (Bolum 9 ile esles)

1. `POST /auth/refresh` istek govdesi (simdilik `{"refresh_token": ...}`)
2. `GET /plants/{id}/calendar` yanit semasi -> `lib/models/calendar_event.dart`
   esnek parse ediyor; openapi.yaml netlesince alan adlarina uyarla.
3. Misafir modu, sosyal giris (Google/Apple) v1.0 kapsam disi birakildi.
