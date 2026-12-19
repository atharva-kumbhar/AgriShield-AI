# AgriShield AI

[![Project checks](https://github.com/atharva-kumbhar/AgriShield-AI/actions/workflows/checks.yml/badge.svg)](https://github.com/atharva-kumbhar/AgriShield-AI/actions/workflows/checks.yml)

A mobile-first workspace for reading pesticide-package labels, correcting OCR text and comparing source-linked product identities. Flutter frontend, FastAPI backend, SQLite and local Tesseract OCR. No cloud API key is required.

## What works

- JPEG/PNG/WebP capture and upload, real Tesseract recognition, raw text review and editable field suggestions.
- Multi-field candidate matching with explicit missing/differing information and mandatory human confirmation.
- Three manufacturer-documented reference identities with source links and retrieval dates.
- Product details and session-only two-product comparison.
- Responsive Field Desk interface and retry/empty/error states.

![Field Desk home](artifacts/screenshots/home-390x844.png)

## Run from source

Requirements: Python3.10+, Flutter3.32.8/Dart3.8.1, and Tesseract with the desired language packs. OCR language support is separate from UI translation. Set TESSERACT_CMD if the executable is not discovered automatically.

From backend, create/activate a virtual environment and run:

```powershell
python -m pip install -r requirements-dev.txt
python -m app.services.catalogue --seed
python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

From mobile, in another terminal:

```powershell
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define=AGRISHIELD_API_URL=http://localhost:8000/api/v1
```

The API base must include `/api/v1`. Android emulators use `http://10.0.2.2:8000/api/v1`; a physical device needs a reachable development API and appropriate network configuration. Physical-device behavior has not been validated by this release.

For a prebuilt loopback preview, build from mobile with `flutter build web --dart-define=AGRISHIELD_API_URL=http://localhost:8100/api/v1`, then run `python preview.py` from the repository root. This helper seeds local references explicitly and starts API8100/web8180 without replacing processes already using those ports. Open http://localhost:8180.

## Check the work

From backend: `python -m unittest discover -s tests -v`.

From mobile: `flutter analyze` and `flutter test`.

Recorded checks:32 backend tests and17 Flutter tests passed, plus clean Flutter analysis and a web build. Actual Tesseract was exercised on a controlled image and separately on a rendered official manufacturer label. These checks establish execution and the tested paths, not field-photo accuracy.

GitHub Actions checks each pushed commit. The history separates the existing baseline, OCR/catalogue backend, app integration, and documentation/evidence. Commits use their actual publication dates.

## Evidence and limits

The starter catalogue contains Coragen, Amistar and Actara identities from official manufacturer pages. It is not a comprehensive or registration-reviewed registry. Manufacturer/registration fields remain unknown where not established by the source. Raw OCR may contain errors and always requires correction/review.

No package authenticity, contents, crop suitability, diagnosis, dosage or treatment conclusion is produced. Field-photo evaluation, full UI localization, persistent history, production authentication/rate limiting and database migrations remain unfinished.

See [backend API](docs/backend.md), [architecture](docs/architecture.md), [verification](docs/verification.md) and [sources](docs/sources.md). The third-party manufacturer document used locally for OCR evaluation is linked as a source and is not redistributed here. The included synthetic OCR image is test data, not a real package label.
