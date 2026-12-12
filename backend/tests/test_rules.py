from config import settings
from rules import decide_recognition


def test_not_a_plant_code_returns_no_plant():
    assert decide_recognition("not_a_plant", 0.99, None) == "no_plant"


def test_missing_species_code_returns_unsupported():
    assert decide_recognition(None, 0.9, None) == "unsupported_species"


def test_low_confidence_returns_unsupported():
    low = settings.species_confidence_threshold - 0.01
    assert decide_recognition("aloe", low, object()) == "unsupported_species"


def test_high_confidence_returns_recognized():
    high = settings.species_confidence_threshold + 0.2
    assert decide_recognition("aloe", high, object()) == "recognized"