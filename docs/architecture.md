# Architecture

Flutter capture -> FastAPI bounded image upload -> local Tesseract -> editable fields -> SQLAlchemy/RapidFuzz candidate retrieval -> source-linked identity record -> session-only comparison.

PIL validates decoded image type and pixel bounds. Tesseract runs without a shell, with timeout/thread bounds and temporary files cleaned after recognition. OCR suggestions preserve uncertainty; they do not establish facts about package contents.

The explicit local catalogue importer is idempotent and preserves existing local edits. Source metadata and field-level evidence are stored separately from product identities. Matching uses an uncalibrated retrieval heuristic and always requires human confirmation in this prototype.

Default storage is local SQLite. Metadata creation supports development; production needs migrations, bounded retrieval, request/concurrency controls, authentication, monitoring and deployment-specific transport/CORS configuration. No generated model facts or automatic pesticide advice are included.
