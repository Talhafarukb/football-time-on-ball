-- =====================================================================
-- Stage 1: row counts and missing-data checks. Nothing is changed here.
-- "sc_receipts" is a view defined in sql/01b_indexes_and_views.sql.
-- Each query starts with "-- CHECK:" so src/run_sql.py can print a title.
-- =====================================================================

-- CHECK: 1. Row counts for every table
SELECT 'sc_matches' AS table_name, COUNT(*) AS row_count FROM sc_matches
UNION ALL SELECT 'sc_lineups', COUNT(*) FROM sc_lineups
UNION ALL SELECT 'sc_events',  COUNT(*) FROM sc_events
UNION ALL SELECT 'sb_matches', COUNT(*) FROM sb_matches
UNION ALL SELECT 'sb_lineups', COUNT(*) FROM sb_lineups
UNION ALL SELECT 'sb_events',  COUNT(*) FROM sb_events;

-- CHECK: 2. Matches without events, without lineups, or without exactly two teams (should be 0)
SELECT 'SkillCorner' AS source, COUNT(*) AS problem_matches
FROM sc_matches m
WHERE (SELECT COUNT(DISTINCT team_id) FROM sc_events  e WHERE e.match_id = m.match_id) <> 2
   OR (SELECT COUNT(DISTINCT team_id) FROM sc_lineups l WHERE l.match_id = m.match_id) <> 2
UNION ALL
SELECT 'StatsBomb', COUNT(*)
FROM sb_matches m
WHERE (SELECT COUNT(DISTINCT team_id) FROM sb_events  e WHERE e.match_id = m.match_id) <> 2
   OR (SELECT COUNT(DISTINCT team_id) FROM sb_lineups l WHERE l.match_id = m.match_id) <> 2;

-- CHECK: 3. Events whose player is not in that match's lineup
SELECT 'SkillCorner' AS source, e.event_type, COUNT(*) AS events,
       COUNT(DISTINCT e.match_id || '-' || e.player_id) AS players
FROM sc_events e
LEFT JOIN sc_lineups l ON l.match_id = e.match_id AND l.player_id = e.player_id
WHERE e.player_id IS NOT NULL AND l.player_id IS NULL
GROUP BY e.event_type
UNION ALL
SELECT 'StatsBomb', e.event_type, COUNT(*), COUNT(DISTINCT e.match_id || '-' || e.player_id)
FROM sb_events e
LEFT JOIN sb_lineups l ON l.match_id = e.match_id AND l.player_id = e.player_id
WHERE e.player_id IS NOT NULL AND l.player_id IS NULL
GROUP BY e.event_type;

-- CHECK: 4. SkillCorner events by type
SELECT event_type, COUNT(*) AS events FROM sc_events GROUP BY event_type ORDER BY events DESC;

-- CHECK: 5. SkillCorner receipts: missing values in the columns we need
SELECT COUNT(*) AS receipts,
       SUM(duration IS NULL)               AS no_duration,
       SUM(overall_pressure_start IS NULL) AS no_pressure_rating,
       SUM(end_type IS NULL)               AS no_end_type,
       SUM(end_type = 'unknown')           AS unknown_end_type,
       SUM(one_touch IS NULL)              AS no_one_touch,
       SUM(player_id IS NULL)              AS no_player,
       SUM(player_position IS NULL)        AS no_position,
       SUM(x_start IS NULL OR y_start IS NULL) AS no_location
FROM sc_receipts;

-- CHECK: 6. SkillCorner receipts: is the pressure rating missing at random? (one-touch vs longer)
SELECT CASE one_touch WHEN 1 THEN 'one-touch' ELSE 'more than one touch' END AS receipt_type,
       COUNT(*) AS receipts,
       MIN(duration) AS min_seconds, MAX(duration) AS max_seconds,
       SUM(overall_pressure_start IS NULL) AS no_pressure_rating,
       ROUND(100.0 * SUM(overall_pressure_start IS NULL) / COUNT(*), 1) AS pct_missing
FROM sc_receipts GROUP BY one_touch;

-- CHECK: 7. SkillCorner receipts: pressure rating missing, by whether the start was matched to tracking
SELECT is_player_possession_start_matched AS start_matched, COUNT(*) AS receipts,
       SUM(overall_pressure_start IS NULL) AS no_pressure_rating,
       ROUND(100.0 * SUM(overall_pressure_start IS NULL) / COUNT(*), 1) AS pct_missing
FROM sc_receipts GROUP BY is_player_possession_start_matched;

-- CHECK: 8. SkillCorner receipts: how many at each pressure level
SELECT overall_pressure_start_id AS level, overall_pressure_start AS label, COUNT(*) AS receipts,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM sc_receipts GROUP BY level, label ORDER BY level;

-- CHECK: 9. SkillCorner receipts per match, with missing and pressure shares
SELECT m.match_id, SUBSTR(m.date_time, 1, 10) AS date, m.home_team, m.away_team,
       COUNT(*) AS receipts, SUM(r.one_touch) AS one_touch,
       SUM(r.overall_pressure_start IS NULL) AS no_rating,
       ROUND(100.0 * AVG(r.overall_pressure_start_id >= 2), 1) AS pct_low_or_more,
       ROUND(100.0 * AVG(r.overall_pressure_start_id >= 3), 1) AS pct_medium_or_more
FROM sc_receipts r JOIN sc_matches m USING (match_id)
GROUP BY m.match_id ORDER BY m.date_time;

-- CHECK: 10. SkillCorner receipts: how they end
SELECT end_type, COUNT(*) AS receipts FROM sc_receipts GROUP BY end_type ORDER BY receipts DESC;

-- CHECK: 11. SkillCorner receipts: does duration equal (end frame - start frame) / 10? (mismatches should be 0)
SELECT SUM(ABS(duration - (frame_end - frame_start) / 10.0) > 0.051) AS mismatches FROM sc_receipts;

-- CHECK: 12. SkillCorner receipts: shortest durations when there is more than one touch
SELECT duration AS seconds, COUNT(*) AS receipts
FROM sc_receipts WHERE one_touch = 0 GROUP BY duration ORDER BY duration LIMIT 5;

-- CHECK: 13. StatsBomb events by period (5 = penalty shoot-out)
SELECT period, COUNT(DISTINCT match_id) AS matches, COUNT(*) AS events FROM sb_events GROUP BY period;

-- CHECK: 14. StatsBomb events we need: missing values and pressure
SELECT event_type, COUNT(*) AS events, SUM(player_id IS NULL) AS no_player,
       SUM(position IS NULL) AS no_position, SUM(x IS NULL) AS no_location,
       SUM(possession IS NULL) AS no_possession,
       SUM(under_pressure) AS under_pressure,
       ROUND(100.0 * AVG(under_pressure), 1) AS pct_under_pressure
FROM sb_events WHERE event_type IN ('Ball Receipt*', 'Pass', 'Shot', 'Dribble', 'Carry')
GROUP BY event_type ORDER BY events DESC;

-- CHECK: 15. StatsBomb ball receipts: completed or not
SELECT COALESCE(receipt_outcome, 'Completed (no outcome written)') AS outcome, COUNT(*) AS receipts,
       SUM(under_pressure) AS under_pressure,
       ROUND(100.0 * AVG(under_pressure), 1) AS pct_under_pressure
FROM sb_events WHERE event_type = 'Ball Receipt*' GROUP BY receipt_outcome;

-- CHECK: 16. Squad players and how many did not play
SELECT 'SkillCorner' AS source, COUNT(*) AS squad_players, SUM(minutes_played IS NULL) AS did_not_play FROM sc_lineups
UNION ALL SELECT 'StatsBomb', COUNT(*), SUM(first_position IS NULL) FROM sb_lineups;
