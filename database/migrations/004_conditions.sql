CREATE TABLE IF NOT EXISTS plant_conditions (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    condition_code  TEXT NOT NULL UNIQUE,
    name_en         TEXT NOT NULL,
    name_tr         TEXT,
    is_healthy      BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS species_conditions (
    species_id    BIGINT NOT NULL REFERENCES plant_species(id) ON DELETE CASCADE,
    condition_id  BIGINT NOT NULL REFERENCES plant_conditions(id) ON DELETE CASCADE,
    PRIMARY KEY (species_id, condition_id)
);

ALTER TABLE plant_analyses ADD COLUMN IF NOT EXISTS condition_id BIGINT REFERENCES plant_conditions(id) ON DELETE SET NULL;
ALTER TABLE plant_analyses ADD COLUMN IF NOT EXISTS condition_confidence NUMERIC(3, 2) CHECK (condition_confidence BETWEEN 0 AND 1);

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_analysis_species_condition') THEN
        ALTER TABLE plant_analyses
            ADD CONSTRAINT fk_analysis_species_condition
            FOREIGN KEY (species_id, condition_id) REFERENCES species_conditions(species_id, condition_id);
    END IF;
END $$;

INSERT INTO plant_conditions (condition_code, name_en, name_tr, is_healthy) VALUES
    ('healthy',            'Healthy',               'Sağlıklı',             TRUE),
    ('anthracnose',        'Anthracnose',           'Antraknoz',            FALSE),
    ('leaf_spot',          'Leaf Spot',             'Yaprak lekesi',        FALSE),
    ('rust',               'Rust',                  'Pas hastalığı',        FALSE),
    ('sunburn',            'Sunburn',               'Güneş yanığı',         FALSE),
    ('dactylopius',        'Dactylopius (Opuntia)', 'Koşinil (Dactylopius)', FALSE),
    ('bacterial_wilt',     'Bacterial Wilt',        'Bakteriyel solgunluk', FALSE),
    ('manganese_toxicity', 'Manganese Toxicity',    'Mangan toksisitesi',   FALSE),
    ('leaf_withering',     'Leaf Withering',        'Yaprak kuruması',      FALSE),
    ('fungal_leaf_spot',   'Fungal Leaf Spot',      'Fungal yaprak lekesi', FALSE),
    ('leaf_tip_necrosis',  'Leaf Tip Necrosis',     'Yaprak ucu kuruması',  FALSE)
ON CONFLICT (condition_code) DO NOTHING;

INSERT INTO species_conditions (species_id, condition_id)
SELECT s.id, c.id
FROM (VALUES
    ('aloe','healthy'), ('aloe','anthracnose'), ('aloe','leaf_spot'), ('aloe','rust'), ('aloe','sunburn'),
    ('cactus','healthy'), ('cactus','dactylopius'),
    ('money_plant','healthy'), ('money_plant','bacterial_wilt'), ('money_plant','manganese_toxicity'),
    ('snake_plant','healthy'), ('snake_plant','anthracnose'), ('snake_plant','leaf_withering'),
    ('spider_plant','healthy'), ('spider_plant','fungal_leaf_spot'), ('spider_plant','leaf_tip_necrosis')
) AS v(species_code, condition_code)
JOIN plant_species s ON s.species_code = v.species_code
JOIN plant_conditions c ON c.condition_code = v.condition_code
ON CONFLICT DO NOTHING;