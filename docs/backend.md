# OCR and source-reference API

- POST /api/v1/scans/ocr: JPEG/PNG/WebP multipart image, optional OCR language. Tesseract returns raw recognized text and conservative editable field suggestions. Recognition errors are retained for review.
- POST /api/v1/products/match: compare submitted identity fields. Every candidate requires human confirmation. Empty/overlong inputs are rejected.
- GET /api/v1/catalogue: imported reference identities.
- GET /api/v1/products/{id}: actual stored identity values, field-level evidence and source URLs/retrieval dates.

Install Tesseract and language packs separately. The executable can be selected by TESSERACT_CMD. Upload byte/pixel bounds, decoded-image validation, temporary cleanup and engine timeout are enforced. Proxy request limits and production concurrency/authentication remain outside this local prototype.

Catalogue: Coragen, Amistar and Actara identities from official FMC/Syngenta India product pages; source wording and URLs are in backend/data/catalogue.json. This is not a registration-reviewed registry or a package-authenticity decision. No dosage or treatment recommendation is produced.

Validation:32 backend tests passed locally, including actual installed-engine recognition of a controlled image. A separate real manufacturer-document image was processed and matched to a source reference; this is not a field-photo accuracy benchmark.
