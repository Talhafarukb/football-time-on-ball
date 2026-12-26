-- =====================================================================
-- Stage 1: the database tables.
--
-- "sc_" tables hold SkillCorner data (main analysis).
-- "sb_" tables hold StatsBomb data (test).
-- The two providers stay in separate tables because they measure
-- different things in different ways.
--
-- Yes/no columns are stored as 1 (yes), 0 (no) or NULL (not recorded).
-- =====================================================================

DROP VIEW  IF EXISTS sc_receipts;
DROP TABLE IF EXISTS sc_events;
DROP TABLE IF EXISTS sc_lineups;
DROP TABLE IF EXISTS sc_matches;
DROP TABLE IF EXISTS sb_events;
DROP TABLE IF EXISTS sb_lineups;
DROP TABLE IF EXISTS sb_matches;

-- ---------- SkillCorner ----------------------------------------------

-- One row per match.
CREATE TABLE sc_matches (
    match_id     INTEGER PRIMARY KEY,
    date_time    TEXT    NOT NULL,
    home_team_id INTEGER NOT NULL,
    home_team    TEXT    NOT NULL,
    away_team_id INTEGER NOT NULL,
    away_team    TEXT    NOT NULL,
    home_score   INTEGER,
    away_score   INTEGER,
    pitch_length REAL,            -- metres; pitches differ in size
    pitch_width  REAL
);

-- One row per player in each match squad (including unused substitutes).
CREATE TABLE sc_lineups (
    match_id       INTEGER NOT NULL REFERENCES sc_matches (match_id),
    player_id      INTEGER NOT NULL,
    team_id        INTEGER NOT NULL,
    player_name    TEXT,
    position       TEXT,          -- detailed role, e.g. LCB
    position_group TEXT,          -- broad role, e.g. Central Defender
    minutes_played REAL,          -- NULL = did not play
    PRIMARY KEY (match_id, player_id)
);

-- One row per event, all event types. The raw file has 322 columns;
-- we keep only those this project needs.
CREATE TABLE sc_events (
    match_id       INTEGER NOT NULL REFERENCES sc_matches (match_id),
    event_id       TEXT    NOT NULL,  -- unique inside one match only
    event_index    INTEGER,
    period         INTEGER,
    frame_start    INTEGER,           -- tracking frames: 10 per second
    frame_end      INTEGER,
    time_start     TEXT,
    time_end       TEXT,
    duration       REAL,              -- seconds, first touch to last touch
    event_type     TEXT,
    player_id      INTEGER,
    player_name    TEXT,
    player_position TEXT,
    team_id        INTEGER,
    attacking_side TEXT,
    x_start        REAL,              -- metres from the centre spot
    y_start        REAL,
    x_end          REAL,
    y_end          REAL,
    third_start    TEXT,
    channel_start  TEXT,
    phase_index    INTEGER,
    start_type     TEXT,              -- how the player got the ball
    end_type       TEXT,              -- how the possession ended
    pass_outcome   TEXT,
    one_touch      INTEGER,
    carry          INTEGER,
    is_header      INTEGER,
    -- SkillCorner's five-level pressure rating, and its four ingredients
    overall_pressure_start     TEXT,
    overall_pressure_start_id  INTEGER,  -- 1 = none ... 5 = very high
    time_to_impact_start       TEXT,
    space_constraint_start     TEXT,
    reception_difficulty_start TEXT,
    passing_option_ease_start  TEXT,
    -- Data quality flags
    is_player_possession_start_matched INTEGER,
    is_player_possession_end_matched   INTEGER,
    is_previous_pass_matched           INTEGER,
    fully_extrapolated                 INTEGER,
    PRIMARY KEY (match_id, event_id)
);

-- ---------- StatsBomb ------------------------------------------------

CREATE TABLE sb_matches (
    match_id     INTEGER PRIMARY KEY,
    match_date   TEXT    NOT NULL,
    stage        TEXT,
    home_team_id INTEGER NOT NULL,
    home_team    TEXT    NOT NULL,
    away_team_id INTEGER NOT NULL,
    away_team    TEXT    NOT NULL,
    home_score   INTEGER,
    away_score   INTEGER
);

-- One row per player in each match squad (including unused substitutes).
CREATE TABLE sb_lineups (
    match_id       INTEGER NOT NULL REFERENCES sb_matches (match_id),
    player_id      INTEGER NOT NULL,
    team_id        INTEGER NOT NULL,
    player_name    TEXT,
    first_position TEXT,          -- NULL = did not play
    PRIMARY KEY (match_id, player_id)
);

-- One row per event, all event types.
CREATE TABLE sb_events (
    event_id        TEXT    NOT NULL,
    match_id        INTEGER NOT NULL REFERENCES sb_matches (match_id),
    event_index     INTEGER NOT NULL,  -- order of events in the match
    period          INTEGER NOT NULL,  -- 5 = penalty shoot-out
    timestamp       TEXT    NOT NULL,  -- restarts from 0 each period
    period_seconds  REAL    NOT NULL,  -- same timestamp, in seconds
    duration        REAL,
    event_type      TEXT    NOT NULL,
    possession      INTEGER,
    possession_team_id INTEGER,
    play_pattern    TEXT,
    team_id         INTEGER,
    player_id       INTEGER,           -- NULL for team events (e.g. line-ups)
    player_name     TEXT,
    position        TEXT,
    x               REAL,              -- 0-120, always attacking towards 120
    y               REAL,              -- 0-80
    -- StatsBomb only writes under_pressure when it is TRUE, so we store
    -- "not written" as 0. We cannot tell "no" apart from "not recorded".
    under_pressure  INTEGER NOT NULL,
    receipt_outcome TEXT,              -- "Incomplete", or NULL = completed
    pass_outcome    TEXT,              -- NULL = completed pass
    pass_height     TEXT,
    pass_type       TEXT,              -- set pieces etc.; NULL = open play
    dribble_outcome TEXT,
    shot_outcome    TEXT,
    PRIMARY KEY (match_id, event_index)
);
