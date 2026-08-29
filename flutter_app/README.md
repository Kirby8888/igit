# Flutter Patient App

This Flutter project includes both the patient mobile app and a doctor-facing mobile app for the Laravel system in this repository.

## Patient Account Flow

The web patient portal is the source account for patients. The Flutter patient app signs in to that same Laravel patient account, fetches the shared patient record from `/api/patient/me`, and saves profile updates back to `/api/patient/profile`.

```text
Web patient portal -> Laravel API / MySQL -> Flutter patient app
```

## Patient Booking Flow

The Flutter patient booking journey is:

```text
Browse clinic -> Book appointment -> Fill patient information record -> Booking completed
```

## Backend API

The patient mobile app expects the Laravel backend to expose these routes:

- `POST /api/patient/login`
- `POST /api/patient/google/login`
- `POST /api/patient/register`
- `POST /api/patient/logout`
- `GET /api/patient/me`
- `GET /api/patient/dashboard`
- `GET /api/patient/appointments`
- `GET /api/patient/book/availability`
- `POST /api/patient/book`
- `GET /api/patient/records`
- `GET /api/patient/profile`
- `PUT /api/patient/profile`
- `GET /api/patient/settings`
- `PUT /api/patient/settings`
- `GET /api/patient/clinics`

The doctor mobile app expects these routes:

- `POST /api/doctor/login`
- `POST /api/doctor/logout`
- `GET /api/doctor/me`
- `GET /api/doctor/dashboard`
- `GET /api/doctor/appointments`
- `GET /api/doctor/patients/{patient}/dental-chart` if full chart refresh is not included in appointment payloads
- `GET /api/doctor/patients/{patient}/intraoral-examination` or `GET /api/doctor/patients/{patient}/intraoral-examinations/latest`
- `PUT`, `PATCH`, or `POST /api/doctor/patients/{patient}/dental-chart` for saving intraoral dental chart fields
- `POST /api/doctor/treatments`
- `GET /api/doctor/profile`
- `PUT /api/doctor/profile`

See `docs/laravel_doctor_dental_chart_route.md` for the Laravel route and
controller snippet needed by the Flutter doctor dental chart save action.

Doctor appointment payloads should include the nested patient record when the
chart endpoint is not available:

```json
{
  "patient": {
    "id": 6,
    "patient_id": "P-0006",
    "full_name": "Patient Name",
    "phone": "09170000000",
    "date_of_birth": "1995-01-01",
    "address": "Patient address",
    "occupation": "Occupation",
    "emergency_contact_name": "Contact Name",
    "emergency_contact_phone": "09171111111",
    "dental_chart_patient_record": {
      "previous_dentist": "Previous dentist",
      "last_dental_visit": "2026-04-01",
      "physician_name": "Physician",
      "physician_specialty": "Specialty",
      "physician_office": "Office address",
      "physician_phone": "09172222222",
      "bleeding_time": "Normal",
      "blood_type": "O+",
      "blood_pressure": "120/80"
    }
  }
}
```

Saved intraoral examination responses may return the record under
`intraoral_examination`, `examination`, `record`, or `data`. The Flutter doctor
app reads dental chart marks from `tooth_chart`, `tooth_conditions`, `teeth`, or
`odontogram`:

```json
{
  "intraoral_examination": {
    "id": 12,
    "examination_date": "2026-04-19",
    "chief_complaint": "Pain on lower left molar",
    "oral_hygiene": "Fair",
    "gingiva": "Mild inflammation",
    "tooth_chart": {
      "82": ["Im"],
      "81": ["S"],
      "74": ["JC"]
    }
  }
}
```

## Quick Start

1. Install Flutter SDK.
2. From `flutter_app`, run `flutter create .` if you want platform folders generated.
3. Run `flutter pub get`.
4. Update the API base URL in `lib/src/core/config/app_config.dart`.
5. Start Laravel with `php artisan serve`.
6. Run the patient app with `flutter run -t lib/main.dart`.
7. Run the doctor app with `flutter run -t lib/main_doctor.dart`.

## Google Sign-In For Flutter Web

Flutter web does not read the Laravel `.env` file directly. If you want Google sign-in in the Flutter web app, pass the Google web client ID into Flutter using `--dart-define`.

Example:

```powershell
flutter run -d chrome --dart-define=GOOGLE_CLIENT_ID=YOUR_WEB_CLIENT_ID
```

If you use VS Code, update `.vscode/launch.json` and replace:

`PASTE_YOUR_GOOGLE_WEB_CLIENT_ID_HERE`

with your real Google web client ID, then launch `Flutter Web (Chrome)`.

For the doctor app, use a launch configuration that points to `flutter_app/lib/main_doctor.dart`.

## Google Sign-In For Android

Android Google sign-in needs native Google OAuth app registration in addition to the Flutter button code.

1. Replace the default Android `applicationId` in `android/app/build.gradle.kts` with your real package name.
2. Create an Android OAuth client in Google Cloud for that package name and SHA-1 certificate fingerprint.
3. Create or reuse a Web OAuth client in Google Cloud.
4. Run Flutter with the web client ID as `GOOGLE_SERVER_CLIENT_ID`.

Example:

```powershell
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID
```

Notes:

- `GOOGLE_CLIENT_ID` is for Flutter web.
- `GOOGLE_SERVER_CLIENT_ID` is the web OAuth client ID used by the mobile app flow.
- This repository currently does not include a `google-services.json` file, so you still need to register the Android app correctly in Google Cloud before Google login can succeed.

## Default Local URLs

- Android emulator: `http://10.0.2.2:8000/api`
- iOS simulator: `http://127.0.0.1:8000/api`
- Physical device: use your computer's LAN IP

## Offline Viewing

The patient app now keeps a local cache for key patient data on the device. When the phone loses internet access, the app can fall back to the most recently synced profile, dashboard, appointments, records, settings, and clinic list.

- MySQL remains the main database on the Laravel backend.
- SQLite is used inside the Flutter app for offline viewing on mobile.
- Booking availability, chatbot replies, login, and profile/settings updates still require a live backend connection.
