# Architecture and evidence rules

```text
Flutter Material 3 app → FastAPI /api/v1 → SQLAlchemy → SQLite (local) / PostgreSQL (deployment)
                                               ↘ sources, field evidence, verification history
```

The database and deterministic matching rules are authoritative. Matching compares available fields with configurable weights (brand .30, ingredient .25, concentration .15, formulation .10, manufacturer .10, registration .10); missing fields are excluded from the denominator. A brand-only fuzzy candidate is capped at .45 and requires human confirmation. These are initial heuristic scores, not calibrated probabilities. No labelled evaluation data is included.

Statuses reserved by the product: `verified`, `partially_verified`, `multiple_possible_matches`, `conflicting_sources`, `insufficient_evidence`, `not_found`. In the absence of source-reviewed records, APIs report insufficient evidence or not found. A label mismatch does not establish counterfeiting, and a photograph cannot establish package contents.

The first schema uses SQLAlchemy metadata creation for local development. Add Alembic revision files before deploying or evolving persistent databases. Uploads are size and MIME limited but are not yet persisted or OCR processed. Production needs authentication, rate limiting, retention/deletion controls, malware-safe image processing, secrets management, monitoring, backup policy and deployment-specific CORS.

## Future source adapters

Keep each adapter responsible for permitted retrieval and provenance. Record source publisher, original URL, title, retrieval/publication dates, attribution notes and hashes where appropriate. Preserve source text and attach evidence to individual fields. Never overwrite reviewed values silently. Source discovery itself does not establish accuracy; review every record and its use scope.
