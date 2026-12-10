
from config import settings


def decide_recognition(species_code, confidence, species) -> str:
    if species_code == "not_a_plant":
        return "no_plant"
    if species_code is None or species is None or confidence is None:
        return "unsupported_species"
    if confidence < settings.species_confidence_threshold:
        return "unsupported_species"
    return "recognized"

def calculate_care_score(template, environment) -> int:
    if environment is None:
        return None
    score = 10

    distance = 0
    if environment.temperature_c < template.temp_min_c:
        distance = template.temp_min_c - environment.temperature_c
    elif environment.temperature_c > template.temp_max_c:
        distance = environment.temperature_c - template.temp_max_c
    score = score - min(5, round(distance))

    humidity_distance = 0
    if environment.humidity_pct < template.humidity_min_pct:
        humidity_distance = template.humidity_min_pct - environment.humidity_pct
    elif environment.humidity_pct > template.humidity_max_pct:
        humidity_distance = environment.humidity_pct - template.humidity_max_pct
    score = score - min(5, round(humidity_distance / 5))

    return max(0, score)

def build_summary(recognition_status, species_name, health_percent, care_score) -> str:
    if recognition_status == "no_plant":
        return "Fotoğrafta bitki tespit edilemedi."
    if recognition_status == "unsupported_species":
        return "Bitki görünüyor ancak türü desteklenmiyor veya tanıma güveni düşük."
    if health_percent >= 80:
        text = f"{species_name} sağlıklı görünüyor."
    elif health_percent >= 50:
        text = f"{species_name} dikkat gerektiriyor."
    else:
        text = f"{species_name} bakıma ihtiyaç duyuyor."
    if care_score is not None:
        if care_score >= 8:
            text += " Ortam bu bitki için uygun."
        elif care_score >= 5:
            text += " Ortam kısmen uygun."
        else:
            text += " Ortam bu bitki için uygun değil."
    return text

def status_label(health_percent):
    if health_percent is None:
        return None
    if health_percent >= 80:
        return "Çok iyi"
    if health_percent >= 60:
        return "İyi"
    if health_percent >= 40:
        return "Dikkat"
    return "Kötü"

     