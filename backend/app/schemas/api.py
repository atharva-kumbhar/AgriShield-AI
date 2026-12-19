from pydantic import BaseModel, Field

class CandidateField(BaseModel):
    value: str | None = None

class MatchRequest(BaseModel):
    brand: str | None = None
    ingredient: str | None = None
    concentration: str | None = None
    formulation: str | None = None
    manufacturer: str | None = None
    registration_id: str | None = None

class Candidate(BaseModel):
    product_id: int
    brand: str
    status: str
    score: float
    fields: dict[str, float]
    missing_fields: list[str]
    conflicts: list[str]
    method: str
    human_confirmation_required: bool

class SearchResponse(BaseModel):
    query: str
    results: list[Candidate]
    status: str

class ScanResponse(BaseModel):
    extracted_text: str
    engine: str
    status: str
    message: str
