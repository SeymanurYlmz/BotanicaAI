from config import settings


def decide_recognition(species_code, confidence, species) -> str:
    if species_code is None:
        return "no_plant"
    if species is None or confidence < settings.species_confidence_threshold:
        return "unsupported_species"
    return "recognized"