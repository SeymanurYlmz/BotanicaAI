import random

SPECIES_CODES = ["aloe", "cactus", "money_plant", "snake_plant", "spider_plant"]


def analyze_photo(photo_path: str) -> dict:
    index = random.randrange(len(SPECIES_CODES))
    confidence = round(random.uniform(0.5, 0.98), 2)
    rest = (1 - confidence) / (len(SPECIES_CODES) - 1)
    probabilities = {code: round(rest, 4) for code in SPECIES_CODES}
    probabilities[SPECIES_CODES[index]] = confidence
    return {
        "species_code": SPECIES_CODES[index],
        "ai_class_index": index,
        "species_confidence": confidence,
        "health_percent": random.randint(40, 95),
        "model_version": "mock-v0.1",
        "probabilities": probabilities,
    }