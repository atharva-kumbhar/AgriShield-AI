# AgriShield AI

Pesticide-package information workspace built with Flutter and FastAPI.

## Baseline

This first repository milestone preserves the existing application foundation: local product search, image selection, crop browsing and explicit missing-data states. OCR, a sourced catalogue and the completed comparison journey are introduced in subsequent commits.

## Run

Backend: create a Python3.10+ virtual environment, install backend/requirements.txt, then run `python -m uvicorn app.main:app --host 127.0.0.1 --port 8000` from backend.

Mobile: run `flutter pub get` and `flutter run` from mobile. Use Flutter3.32.8/Dart3.8.1 for the recorded checks. Web development uses `flutter run -d chrome --web-port 8080 --dart-define=AGRISHIELD_API_URL=http://localhost:8000/api/v1`.

No package authenticity, registration, treatment or diagnostic claims are made. This is a development prototype with incomplete catalogue coverage.

## Backend milestone

The API now performs real Tesseract OCR and exposes three manufacturer-documented identity references with citations. Run `python -m app.services.catalogue --seed` from backend to import the local reference data explicitly. No model or cloud API key is required. The mobile OCR/source/comparison journey follows in the next commit.

See [backend API](docs/backend.md) for behavior and limits.

## Application milestone

The Field Desk app now connects photo capture to real OCR, editable recognized fields, catalogue matching, field-level source details and two-reference comparison. The starter catalogue has three identities; it does not establish registration, package authenticity or crop suitability. Scan images are processed transiently and comparison selections last for this session.
