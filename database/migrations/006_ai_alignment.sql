UPDATE plant_conditions SET condition_code = 'dactylopius_opuntia' WHERE condition_code = 'dactylopius';
UPDATE plant_conditions SET condition_code = 'bacterial_wilt_disease' WHERE condition_code = 'bacterial_wilt';

UPDATE plant_species
SET name_tr = 'Para Çiçeği (Salon Sarmaşığı)',
    name_en = 'Money plant (pothos)',
    scientific_name = 'Epipremnum aureum'
WHERE species_code = 'money_plant';

UPDATE plant_species SET scientific_name = 'Dracaena trifasciata' WHERE species_code = 'snake_plant';

UPDATE species_care_templates
SET watering_interval_days = 7,
    light_requirement = 'medium',
    temp_min_c = 16,
    temp_max_c = 29,
    humidity_min_pct = 40,
    humidity_max_pct = 60,
    pot_type = 'Asılabilir veya drenaj delikli saksı',
    soil_type = 'Hafif, nemi tutan torf karışımı',
    fertilizer_interval_days = 30,
    extra_notes = 'Aşırı sudan kaçının, kökler çürüyebilir. Dolaylı ışık sever. Kedi ve köpekler için zararlıdır.'
WHERE species_id = (SELECT id FROM plant_species WHERE species_code = 'money_plant');

UPDATE plant_facts
SET title = 'Pothos suda köklenir',
    content = 'Altın pothosun (Epipremnum aureum) kesilen bir sürgünü, bir bardak suda birkaç hafta içinde kök salar. Köklendikten sonra toprağa dikerek yeni bir bitki elde edebilirsiniz.',
    category = 'ilginç'
WHERE title = 'Para çiçeği bir yapraktan çoğalır';

UPDATE plant_facts
SET title = 'Pothos ve evcil hayvanlar',
    content = 'Altın pothos kedi ve köpekler için zararlıdır; yaprakları ağızda tahrişe ve mide rahatsızlığına yol açabilir. Evcil hayvanınız varsa ulaşamayacağı bir yere koyun.',
    category = 'bakım ipucu'
WHERE title = 'Para ağacı Güney Afrika’dan geliyor';