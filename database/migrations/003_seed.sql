INSERT INTO plant_species (species_code, name_tr, name_en, scientific_name) VALUES
    ('aloe',         'Aloe',           'Aloe',                       'Aloe spp.'),
    ('cactus',       'Kaktüs',         'Cactus',                     NULL),
    ('money_plant',  'Para Çiçeği',    'Jade plant (money plant)',   'Crassula ovata'),
    ('snake_plant',  'Paşa Kılıcı',    'Snake plant',                'Sansevieria trifasciata'),
    ('spider_plant', 'Kurdele Çiçeği', 'Spider plant',               'Chlorophytum comosum')
ON CONFLICT (species_code) DO NOTHING;

INSERT INTO species_care_templates
    (species_id, watering_interval_days, light_requirement, temp_min_c, temp_max_c,
     humidity_min_pct, humidity_max_pct, pot_type, soil_type, fertilizer_interval_days, extra_notes)
SELECT s.id, v.watering, v.light, v.tmin, v.tmax, v.hmin, v.hmax, v.pot, v.soil, v.fert, v.notes
FROM (VALUES
    ('aloe',         14, 'high',   10, 30, 30, 50, 'Kil (terracotta) saksı, drenaj delikli', 'Kumlu, kaktüs toprağı karışımı',    60, 'Çok az sulayın, toprak tamamen kurumadan sulamayın. Ani ve sert öğle güneşinden koruyun.'),
    ('cactus',       14, 'high',   10, 32, 20, 40, 'Kil (terracotta) saksı, drenaj delikli', 'Kumlu, kaktüs toprağı karışımı',    60, 'Kışın sulamayı ayda bire indirin. Bol ışık sever.'),
    ('money_plant',  14, 'high',   10, 28, 30, 50, 'Kil (terracotta) saksı, drenaj delikli', 'Kumlu, sukulent toprağı karışımı',   60, 'Toprak tamamen kurumadan sulamayın, fazla su kök çürümesine yol açar. Kışın sulamayı azaltın. Bol ışık sever.'),
    ('snake_plant',  14, 'medium', 15, 30, 30, 50, 'Kil (terracotta) saksı',                 'Kumlu, kaktüs toprağı karışımı',      60, 'Fazla sudan kaçının; toprak tamamen kurumadan sulamayın.'),
    ('spider_plant', 7,  'medium', 13, 27, 40, 60, 'Drenaj delikli saksı',                   'Hafif, iyi drene olan torf karışımı', 30, 'Yaprak uçları kuruyorsa dinlendirilmiş su kullanın ve ortam nemini artırın.')
) AS v(code, watering, light, tmin, tmax, hmin, hmax, pot, soil, fert, notes)
JOIN plant_species s ON s.species_code = v.code
ON CONFLICT (species_id) DO NOTHING;