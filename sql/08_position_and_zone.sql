-- =====================================================================
-- Stage 4: compare like with like, by position group and pitch zone.
--
-- ZONES (chosen from the DRILLPITCH article on pitch zones and lanes):
--   3 thirds: defensive, middle, attacking
--   5 lanes : wide left, half-space left, centre, half-space right, wide right
--   Zone 14 : "just outside the opponent's penalty box". We use: attacking
--             third + centre lane + not yet inside the box.
--
-- Lane edges are pitch markings: the centre lane is as wide as the goal area
-- and the half-spaces reach the edge of the penalty area. SkillCorner
-- supplies these lanes; we draw the same ones on StatsBomb's 120 x 80 pitch.
-- The zone is where the player RECEIVED the ball.
-- =====================================================================

DROP VIEW IF EXISTS like_rows;
CREATE VIEW like_rows AS
-- SkillCorner: timed = pass or shot after more than one touch; quick = one-touch
SELECT
    'SkillCorner' AS source, t.match_id, t.seconds,
    CASE t.pressure_group WHEN 'pressured' THEN 1 ELSE 0 END AS pressured,
    t.is_action,
    CASE WHEN t.is_action = 1 AND t.one_touch = 0 THEN 1 ELSE 0 END AS timed,
    CASE WHEN t.is_action = 1 AND t.one_touch = 1 THEN 1 ELSE 0 END AS quick,
    CASE WHEN t.ending = 'possession_loss' THEN 1 ELSE 0 END AS lost,
    CASE WHEN t.player_position = 'GK'                        THEN 'Goalkeeper'
         WHEN t.player_position IN ('CB', 'LCB', 'RCB')       THEN 'Centre-back'
         WHEN t.player_position IN ('LB', 'RB', 'LWB', 'RWB') THEN 'Full-back'
         WHEN t.player_position IN ('DM', 'LDM', 'RDM', 'LM', 'RM', 'AM') THEN 'Midfielder'
         WHEN t.player_position IN ('LW', 'RW', 'LF', 'RF')   THEN 'Wide attacker'
         WHEN t.player_position = 'CF'                        THEN 'Centre-forward'
         ELSE 'Unknown' END AS position_group,
    CASE e.third_start WHEN 'defensive_third' THEN '1 defensive'
                       WHEN 'middle_third'    THEN '2 middle'
                       WHEN 'attacking_third' THEN '3 attacking' END AS third,
    CASE e.channel_start WHEN 'wide_left'        THEN '1 wide left'
                         WHEN 'half_space_left'  THEN '2 half-space left'
                         WHEN 'center'           THEN '3 centre'
                         WHEN 'half_space_right' THEN '4 half-space right'
                         WHEN 'wide_right'       THEN '5 wide right' END AS lane,
    -- the penalty box is 16.5 m deep; x = 0 is the halfway line
    CASE WHEN e.third_start = 'attacking_third' AND e.channel_start = 'center'
          AND e.x_start < m.pitch_length / 2 - 16.5 THEN 1 ELSE 0 END AS zone_14
FROM sc_compare t
JOIN sc_events  e ON e.match_id = t.match_id AND e.event_id = t.event_id
JOIN sc_matches m ON m.match_id = t.match_id
WHERE t.pressure_group <> 'not rated'

UNION ALL

-- StatsBomb: timed = every action; quick = exactly 0 seconds (no one-touch flag)
SELECT
    'StatsBomb', match_id, seconds, under_pressure, is_action, is_action,
    CASE WHEN is_action = 1 AND seconds = 0 THEN 1 ELSE 0 END,
    CASE WHEN ending = 'lost ball' THEN 1 ELSE 0 END,
    CASE WHEN position = 'Goalkeeper'        THEN 'Goalkeeper'
         WHEN position LIKE '%Center Back'   THEN 'Centre-back'
         WHEN position IN ('Left Back', 'Right Back', 'Left Wing Back', 'Right Wing Back') THEN 'Full-back'
         WHEN position IN ('Left Wing', 'Right Wing', 'Left Midfield', 'Right Midfield')   THEN 'Wide attacker'
         WHEN position LIKE '%Midfield'      THEN 'Midfielder'
         WHEN position LIKE '%Forward' OR position = 'Secondary Striker' THEN 'Centre-forward'
         ELSE 'Unknown' END,
    CASE WHEN x < 40 THEN '1 defensive' WHEN x < 80 THEN '2 middle' ELSE '3 attacking' END,
    CASE WHEN y < 18 THEN '1 wide left'  WHEN y < 30 THEN '2 half-space left'
         WHEN y <= 50 THEN '3 centre'    WHEN y <= 62 THEN '4 half-space right'
         ELSE '5 wide right' END,
    CASE WHEN x >= 80 AND x < 102 AND y >= 30 AND y <= 50 THEN 1 ELSE 0 END
FROM sb_compare;

-- Put every receipt into each comparison it belongs to, one row per comparison.
DROP TABLE IF EXISTS like_groups;
CREATE TABLE like_groups AS
SELECT 'overall' AS comparison, 'all receipts' AS grp, r.* FROM like_rows r
UNION ALL SELECT 'position',         position_group,                    r.* FROM like_rows r
UNION ALL SELECT 'third',            third,                             r.* FROM like_rows r
UNION ALL SELECT 'lane',             lane,                              r.* FROM like_rows r
UNION ALL SELECT 'zone (third + lane)', third || ' | ' || lane,         r.* FROM like_rows r
UNION ALL SELECT 'zone 14',          'zone 14',                         r.* FROM like_rows r WHERE zone_14 = 1
UNION ALL SELECT 'position + third', position_group || ' | ' || third,  r.* FROM like_rows r;

-- Medians, shares and sample sizes for every group.
DROP TABLE IF EXISTS like_results;
CREATE TABLE like_results AS
WITH ranked AS (
    SELECT source, comparison, grp, pressured, seconds,
           ROW_NUMBER() OVER (PARTITION BY source, comparison, grp, pressured ORDER BY seconds) AS rn,
           COUNT(*)     OVER (PARTITION BY source, comparison, grp, pressured) AS n
    FROM like_groups WHERE timed = 1),
medians AS (
    SELECT source, comparison, grp, pressured, n,
           AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END) AS median
    FROM ranked GROUP BY source, comparison, grp, pressured),
shares AS (
    SELECT source, comparison, grp, pressured, COUNT(*) AS receipts,
           100.0 * SUM(quick) / SUM(is_action) AS quick_pct,
           100.0 * AVG(lost)                   AS lost_pct
    FROM like_groups GROUP BY source, comparison, grp, pressured)
SELECT source, comparison, grp,
       MAX(CASE pressured WHEN 1 THEN receipts END)  AS receipts_pressured,
       MAX(CASE pressured WHEN 0 THEN receipts END)  AS receipts_not,
       MAX(CASE pressured WHEN 1 THEN n END)         AS timed_pressured,
       MAX(CASE pressured WHEN 0 THEN n END)         AS timed_not,
       MAX(CASE pressured WHEN 1 THEN median END)    AS median_pressured,
       MAX(CASE pressured WHEN 0 THEN median END)    AS median_not,
       MAX(CASE pressured WHEN 1 THEN quick_pct END) AS quick_pct_pressured,
       MAX(CASE pressured WHEN 0 THEN quick_pct END) AS quick_pct_not,
       MAX(CASE pressured WHEN 1 THEN lost_pct END)  AS lost_pct_pressured,
       MAX(CASE pressured WHEN 0 THEN lost_pct END)  AS lost_pct_not
FROM shares LEFT JOIN medians USING (source, comparison, grp, pressured)
GROUP BY source, comparison, grp;
