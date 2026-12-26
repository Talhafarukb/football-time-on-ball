-- =====================================================================
-- Stage 1: indexes and views. Indexes are built after the data is loaded (much faster than
-- updating them row by row). An index is like the index of a book: it
-- helps SQLite find rows quickly, but does not change any data.
-- =====================================================================

-- UNIQUE also makes the load fail if a StatsBomb event appears twice.
CREATE UNIQUE INDEX idx_sb_events_id ON sb_events (event_id);
CREATE INDEX idx_sb_events_type ON sb_events (event_type);
CREATE INDEX idx_sc_events_type ON sc_events (event_type, start_type);

-- The rows for the main analysis: a player possession that started with
-- receiving a team-mate's pass. A view is a saved query, not a copy.
DROP VIEW IF EXISTS sc_receipts;
CREATE VIEW sc_receipts AS
SELECT * FROM sc_events
WHERE event_type = 'player_possession' AND start_type = 'pass_reception';
