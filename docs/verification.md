# Verification record

Publication date: 19 December 2026. The application was developed and checked locally before publication; the commits group existing work into reviewable milestones and do not imply fabricated historical activity.

- Baseline:6 backend tests,1 Flutter test and clean analysis passed before its first push.
- API milestone:32 backend tests passed, including actual installed Tesseract recognition, parser regressions, decoded-image validation, limits, catalogue idempotency, citations and confirmation rules.
- App milestone:17 Flutter tests and clean analysis passed. Coverage includes multipart photo upload, OCR handoff/correction, retry, stale responses, source details, two-product comparison, navigation and narrow/enlarged-text layouts.
- Final local implementation: renderer test and web build passed. A live image request against the delivered API returned actual recognized composition and a source-linked candidate.

The real-document fixture was a rasterized official FMC label, not embedded PDF text. OCR correctly extracted composition but misread some other text; those errors remain available for correction. The document test is not a real-world package-photo accuracy study.

GitHub Actions separately checks pushes in a fresh Linux environment. See the Actions page for current remote results. Physical-device permissions, screen-reader usability, farmer studies, current registration, crop suitability and production security are not established by these tests.
