from pydantic import BaseModel, Field, field_validator, model_validator

class CandidateField(BaseModel):
    value: str | None = None

class MatchRequest(BaseModel):
    brand: str | None = Field(default=None, max_length=240)
    ingredient: str | None = Field(default=None, max_length=240)
    concentration: str | None = Field(default=None, max_length=240)
    formulation: str | None = Field(default=None, max_length=240)
    manufacturer: str | None = Field(default=None, max_length=240)
    registration_id: str | None = Field(default=None, max_length=240)

    @field_validator("brand", "ingredient", "concentration", "formulation", "manufacturer", "registration_id")
    @classmethod
    def strip_optional_field(cls, value):
        return value.strip() or None if value is not None else None

    @model_validator(mode="after")
    def require_label_field(self):
        if not any(self.model_dump().values()):
            raise ValueError("Enter at least one label field")
        return self

class Candidate(BaseModel):
    product_id: int
    brand: str
    status: str
    score: float
    record_fields: dict[str, str | None]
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
