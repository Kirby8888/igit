# Laravel Doctor Dental Chart Route

The Laravel backend is at:

```text
C:\Users\Kirby R. Malasan\Desktop\dental
```

The Flutter doctor app saves intraoral examination data into the existing
`dental_charts` records through this endpoint:

```text
PUT /api/doctor/patients/{patient}/dental-chart
```

The Flutter app also retries `PATCH` and `POST` on the same path. The backend
now accepts all three methods.

## Implemented Backend Files

Routes were added in:

```text
C:\Users\Kirby R. Malasan\Desktop\dental\routes\api.php
```

Controller methods were added to the existing doctor API controller:

```text
C:\Users\Kirby R. Malasan\Desktop\dental\app\Http\Controllers\Api\DoctorPortalApiController.php
```

The routes are:

```php
Route::get('/patients/{patient}/dental-chart', [DoctorPortalApiController::class, 'patientDentalChart']);
Route::match(['put', 'patch', 'post'], '/patients/{patient}/dental-chart', [DoctorPortalApiController::class, 'updatePatientDentalChart']);
Route::get('/patients/{patient}/intraoral-examination', [DoctorPortalApiController::class, 'patientDentalChart']);
Route::get('/patients/{patient}/intraoral-examinations/latest', [DoctorPortalApiController::class, 'patientDentalChart']);
Route::post('/treatments', [DoctorPortalApiController::class, 'storeTreatment']);
```

## Storage Mapping

The mobile intraoral exam saves into the backend's existing dental chart tables:

- `dental_charts` for chart date, physician details, occlusion class, and notes
- `dental_chart_findings` for periodontal, appliance, TMD, x-ray, allergy, and intraoral text findings
- `dental_chart_teeth` and `dental_chart_tooth_statuses` for the odontogram/tooth condition codes
- `treatments` and `treatment_teeth` for doctor treatment records

The Flutter app sends this shape:

```json
{
  "patient_id": 6,
  "appointment_id": 10,
  "intraoral_examination": {
    "examination_date": "2026-04-19",
    "periodontal": {
      "gingivitis": true,
      "early_periodontitis": false,
      "moderate_periodontitis": false,
      "advanced_periodontitis": false
    },
    "occlusion": {
      "class_molar": "Class I / II / III",
      "overjet": true,
      "overbite": false,
      "midline_deviation": false,
      "crossbite": false
    },
    "appliances": {
      "orthodontic": false,
      "stayplate": false,
      "others": ""
    },
    "tmd": {
      "clenching": false,
      "clicking": false,
      "trismus": false,
      "muscle_spasm": false
    },
    "tooth_chart": {
      "82": ["Im"],
      "81": ["S"],
      "74": ["JC"]
    }
  }
}
```

## Verification

The route list now includes:

```text
GET|HEAD       api/doctor/patients/{patient}/dental-chart
PUT|PATCH|POST api/doctor/patients/{patient}/dental-chart
GET|HEAD       api/doctor/patients/{patient}/intraoral-examination
GET|HEAD       api/doctor/patients/{patient}/intraoral-examinations/latest
POST           api/doctor/treatments
```

The targeted backend test is:

```text
php artisan test --filter=DoctorMobileApiTest
```
