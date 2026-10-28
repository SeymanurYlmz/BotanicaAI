CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = clock_timestamp();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TABLE IF NOT EXISTS users (
    id                 BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name          TEXT NOT NULL,
    email              TEXT NOT NULL,
    password_hash      TEXT NOT NULL,
    profile_photo_url  TEXT,
    language           TEXT NOT NULL DEFAULT 'tr',
    created_at         TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    deleted_at         TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_users_email_lower ON users (lower(email));

DROP TRIGGER IF EXISTS trg_users_updated_at ON users;
CREATE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE IF NOT EXISTS environment_conditions (
    id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id        BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    temperature_c  NUMERIC(4, 1) NOT NULL CHECK (temperature_c BETWEEN -10 AND 50),
    humidity_pct   NUMERIC(5, 2) NOT NULL CHECK (humidity_pct BETWEEN 0 AND 100),
    recorded_at    TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE IF NOT EXISTS plant_species (
    id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    species_code     TEXT NOT NULL UNIQUE,
    ai_class_index   INT UNIQUE,
    name_tr          TEXT NOT NULL,
    name_en          TEXT,
    scientific_name  TEXT,
    description      TEXT,
    CONSTRAINT chk_species_code_reserved CHECK (species_code NOT IN ('not_a_plant', 'unknown_plant'))
);

CREATE TABLE IF NOT EXISTS species_care_templates (
    id                        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    species_id                BIGINT NOT NULL UNIQUE REFERENCES plant_species(id) ON DELETE CASCADE,
    watering_interval_days    INT NOT NULL CHECK (watering_interval_days > 0),
    light_requirement         TEXT NOT NULL CHECK (light_requirement IN ('low', 'medium', 'high')),
    temp_min_c                NUMERIC(4, 1),
    temp_max_c                NUMERIC(4, 1),
    humidity_min_pct          NUMERIC(5, 2) CHECK (humidity_min_pct BETWEEN 0 AND 100),
    humidity_max_pct          NUMERIC(5, 2) CHECK (humidity_max_pct BETWEEN 0 AND 100),
    pot_type                  TEXT,
    soil_type                 TEXT,
    fertilizer_interval_days  INT CHECK (fertilizer_interval_days > 0),
    extra_notes               TEXT,
    CONSTRAINT chk_tpl_temp_range CHECK (temp_min_c IS NULL OR temp_max_c IS NULL OR temp_min_c <= temp_max_c),
    CONSTRAINT chk_tpl_hum_range  CHECK (humidity_min_pct IS NULL OR humidity_max_pct IS NULL OR humidity_min_pct <= humidity_max_pct)
);

CREATE TABLE IF NOT EXISTS plants (
    id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id          BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    species_id       BIGINT REFERENCES plant_species(id) ON DELETE SET NULL,
    species_source   TEXT DEFAULT 'ai' CHECK (species_source IN ('ai', 'user')),
    nickname         TEXT,
    cover_photo_url  TEXT,
    notes            TEXT,
    added_at         TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    deleted_at       TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS plant_analyses (
    id                  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id             BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    plant_id            BIGINT REFERENCES plants(id) ON DELETE SET NULL,
    environment_id      BIGINT REFERENCES environment_conditions(id) ON DELETE SET NULL,
    species_id          BIGINT REFERENCES plant_species(id) ON DELETE SET NULL,
    detected_species    TEXT,
    species_confidence  NUMERIC(3, 2) CHECK (species_confidence BETWEEN 0 AND 1),
    recognition_status  TEXT CHECK (recognition_status IN ('recognized', 'unsupported_species', 'no_plant')),
    health_percent      SMALLINT CHECK (health_percent BETWEEN 0 AND 100),
    care_score          SMALLINT CHECK (care_score BETWEEN 0 AND 10),
    summary_text        TEXT,
    status              TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'failed')),
    error_code          TEXT CHECK (error_code IN ('INVALID_IMAGE', 'AI_TIMEOUT', 'AI_INVALID_OUTPUT', 'AI_UNAVAILABLE')),
    model_version       TEXT,
    raw_ai_response     JSONB,
    photo_url           TEXT NOT NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    analyzed_at         TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS care_recommendations (
    id                        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    analysis_id               BIGINT NOT NULL UNIQUE REFERENCES plant_analyses(id) ON DELETE CASCADE,
    watering_interval_days    INT CHECK (watering_interval_days > 0),
    light_requirement         TEXT CHECK (light_requirement IN ('low', 'medium', 'high')),
    temp_min_c                NUMERIC(4, 1),
    temp_max_c                NUMERIC(4, 1),
    humidity_min_pct          NUMERIC(5, 2) CHECK (humidity_min_pct BETWEEN 0 AND 100),
    humidity_max_pct          NUMERIC(5, 2) CHECK (humidity_max_pct BETWEEN 0 AND 100),
    pot_type                  TEXT,
    soil_type                 TEXT,
    fertilizer_interval_days  INT CHECK (fertilizer_interval_days > 0),
    extra_notes               TEXT,
    CONSTRAINT chk_rec_temp_range CHECK (temp_min_c IS NULL OR temp_max_c IS NULL OR temp_min_c <= temp_max_c),
    CONSTRAINT chk_rec_hum_range  CHECK (humidity_min_pct IS NULL OR humidity_max_pct IS NULL OR humidity_min_pct <= humidity_max_pct)
);

CREATE TABLE IF NOT EXISTS care_reminders (
    id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plant_id       BIGINT NOT NULL REFERENCES plants(id) ON DELETE CASCADE,
    care_type      TEXT NOT NULL CHECK (care_type IN ('watering', 'fertilizing')),
    interval_days  INT NOT NULL CHECK (interval_days > 0),
    next_due_date  DATE NOT NULL,
    is_active      BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_reminder_plant_type UNIQUE (plant_id, care_type)
);

CREATE TABLE IF NOT EXISTS care_logs (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plant_id      BIGINT NOT NULL REFERENCES plants(id) ON DELETE CASCADE,
    care_type     TEXT NOT NULL CHECK (care_type IN ('watering', 'fertilizing')),
    performed_at  TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    note          TEXT
);

CREATE TABLE IF NOT EXISTS user_settings (
    user_id                 BIGINT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    watering_notif_enabled  BOOLEAN NOT NULL DEFAULT TRUE,
    daily_fact_enabled      BOOLEAN NOT NULL DEFAULT TRUE,
    reminder_time           TIME NOT NULL DEFAULT '09:00:00',
    timezone                TEXT NOT NULL DEFAULT 'Europe/Istanbul'
);

CREATE TABLE IF NOT EXISTS device_tokens (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    push_token  TEXT NOT NULL,
    platform    TEXT NOT NULL CHECK (platform IN ('ios', 'android')),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT uq_device_user_token UNIQUE (user_id, push_token)
);

CREATE TABLE IF NOT EXISTS notifications (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id       BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type          TEXT NOT NULL CHECK (type IN ('watering', 'daily_fact')),
    plant_id      BIGINT REFERENCES plants(id) ON DELETE SET NULL,
    fact_id       BIGINT,
    scheduled_at  TIMESTAMPTZ NOT NULL,
    sent_at       TIMESTAMPTZ,
    status        TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'sent', 'failed'))
);

CREATE INDEX IF NOT EXISTS idx_env_user_recorded      ON environment_conditions (user_id, recorded_at DESC);
CREATE INDEX IF NOT EXISTS idx_plants_user_id         ON plants (user_id) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_plants_species_id      ON plants (species_id);
CREATE INDEX IF NOT EXISTS idx_analyses_user_created  ON plant_analyses (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_analyses_plant_id      ON plant_analyses (plant_id);
CREATE INDEX IF NOT EXISTS idx_reminders_next_due     ON care_reminders (next_due_date) WHERE is_active;
CREATE INDEX IF NOT EXISTS idx_care_logs_plant        ON care_logs (plant_id, performed_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id  ON notifications (user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_due      ON notifications (scheduled_at) WHERE status = 'pending';