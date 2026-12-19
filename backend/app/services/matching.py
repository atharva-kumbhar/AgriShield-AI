import re
from rapidfuzz.fuzz import ratio

WEIGHTS = {"brand": .30, "ingredient": .25, "concentration": .15, "formulation": .10, "manufacturer": .10, "registration_id": .10}

def normalize(value: str | None) -> str:
    if not value:
        return ""
    value = value.casefold().replace("µ", "u").replace("μ", "u")
    value = re.sub(r"\s+", " ", value.strip())
    value = re.sub(r"\b(millilitre|milliliter)\b", "ml", value)
    return value

def score_product(query: dict, product: dict) -> dict:
    scores, missing, conflicts = {}, [], []
    for field, weight in WEIGHTS.items():
        left, right = normalize(query.get(field)), normalize(product.get(field))
        if not left:
            missing.append(field)
        elif not right:
            missing.append(f"catalogue:{field}")
        else:
            value = ratio(left, right) / 100
            scores[field] = round(value, 3)
            if value < .75:
                conflicts.append(field)
    total_weight = sum(WEIGHTS[k] for k in scores)
    score = sum(scores[k] * WEIGHTS[k] for k in scores) / total_weight if total_weight else 0.0
    # A brand-only fuzzy match is never enough to establish identity.
    if set(scores) <= {"brand"}:
        score = min(score, .45)
    return {"score": round(score, 3), "fields": scores, "missing_fields": missing, "conflicts": conflicts,
            "method": "weighted_normalized_fuzzy", "human_confirmation_required": bool(conflicts or len(scores) < 3 or score < .85)}
