-- =====================================================================
-- Stage 3 report. Read only. Groups are defined in 06_pressure_groups.sql.
-- These are simple comparisons of all receipts together. They do not yet
-- allow for position or pitch zone (Stage 4), and they do not show that
-- pressure causes anything.
-- "middle half" = the range from the 25% point to the 75% point.
-- =====================================================================

-- CHECK: 1. SkillCorner: receipts in each group
SELECT pressure_group, COUNT(*) AS receipts,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM sc_compare GROUP BY pressure_group;

-- CHECK: 2. SkillCorner MAIN RESULT: seconds to pass or shot, more than one touch
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY pressure_group ORDER BY seconds) AS rn,
              COUNT(*)     OVER (PARTITION BY pressure_group) AS n
    FROM sc_compare WHERE is_action = 1 AND one_touch = 0 AND pressure_group <> 'not rated')
SELECT pressure_group, n AS receipts, ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds,
       MIN(CASE WHEN rn >= 0.25 * n THEN seconds END) AS middle_half_from, MIN(CASE WHEN rn >= 0.75 * n THEN seconds END) AS middle_half_to
FROM ranked GROUP BY pressure_group;

-- CHECK: 3. SkillCorner: one-touch share of actions
SELECT pressure_group, COUNT(*) AS actions, SUM(one_touch) AS one_touch,
       ROUND(100.0 * AVG(one_touch), 1) AS pct_one_touch
FROM sc_compare WHERE is_action = 1 GROUP BY pressure_group;

-- CHECK: 4. SkillCorner: median when one-touch actions are included as 0 seconds
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY pressure_group ORDER BY seconds) AS rn,
              COUNT(*)     OVER (PARTITION BY pressure_group) AS n
    FROM sc_compare WHERE is_action = 1 AND pressure_group <> 'not rated')
SELECT pressure_group, n AS receipts, ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds
FROM ranked GROUP BY pressure_group;

-- CHECK: 5. SkillCorner: how receipts end (percent of all receipts in the group)
SELECT pressure_group, COUNT(*) AS receipts,
       ROUND(100.0 * AVG(is_action), 1)                    AS pct_pass_or_shot,
       SUM(ending = 'possession_loss')                     AS lost_ball,
       ROUND(100.0 * AVG(ending = 'possession_loss'), 1)   AS pct_lost_ball,
       ROUND(100.0 * AVG(ending = 'foul_suffered'), 1)     AS pct_foul_won
FROM sc_compare GROUP BY pressure_group;

-- CHECK: 6. SkillCorner: all five levels (does the answer depend on the cut-off?)
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY overall_pressure_start_id ORDER BY seconds) AS rn,
              COUNT(*)     OVER (PARTITION BY overall_pressure_start_id) AS n
    FROM sc_compare WHERE is_action = 1 AND one_touch = 0 AND overall_pressure_start_id IS NOT NULL)
,
levels AS (
    SELECT overall_pressure_start_id AS level, COUNT(*) AS receipts,
           ROUND(100.0 * AVG(ending = 'possession_loss'), 1) AS pct_lost_ball,
           ROUND(100.0 * SUM(one_touch = 1 AND is_action = 1) / SUM(is_action), 1) AS pct_one_touch
    FROM sc_compare WHERE overall_pressure_start_id IS NOT NULL GROUP BY level)
SELECT r.overall_pressure_start_id AS level, r.overall_pressure_start AS label, l.receipts AS all_receipts,
       n AS longer_actions, ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds, l.pct_one_touch, l.pct_lost_ball
FROM ranked r JOIN levels l ON l.level = r.overall_pressure_start_id
GROUP BY r.overall_pressure_start_id ORDER BY r.overall_pressure_start_id;

-- CHECK: 7. SkillCorner: same comparison inside each match (more than one touch)
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY match_id, pressure_group ORDER BY seconds) AS rn,
              COUNT(*)     OVER (PARTITION BY match_id, pressure_group) AS n
    FROM sc_compare WHERE is_action = 1 AND one_touch = 0 AND pressure_group <> 'not rated')
,
medians AS (
    SELECT match_id, pressure_group, ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS med FROM ranked GROUP BY match_id, pressure_group),
pairs AS (
    SELECT p.match_id, p.med AS pressured, f.med AS not_pressured
    FROM medians p JOIN medians f USING (match_id)
    WHERE p.pressure_group = 'pressured' AND f.pressure_group = 'not pressured')
SELECT COUNT(*) AS matches, SUM(pressured < not_pressured) AS pressured_quicker,
       SUM(pressured = not_pressured) AS same, SUM(pressured > not_pressured) AS pressured_slower,
       ROUND(MIN(pressured - not_pressured), 2) AS lowest_difference,
       ROUND(MAX(pressured - not_pressured), 2) AS highest_difference
FROM pairs;

-- CHECK: 8. StatsBomb: seconds to pass, shot or dribble
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY pressure_group ORDER BY seconds) AS rn,
              COUNT(*)     OVER (PARTITION BY pressure_group) AS n
    FROM sb_compare WHERE is_action = 1)
SELECT pressure_group, n AS receipts, ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds,
       MIN(CASE WHEN rn >= 0.25 * n THEN seconds END) AS middle_half_from, MIN(CASE WHEN rn >= 0.75 * n THEN seconds END) AS middle_half_to,
       SUM(seconds = 0) AS exactly_zero, ROUND(100.0 * AVG(seconds = 0), 1) AS pct_exactly_zero
FROM ranked GROUP BY pressure_group;

-- CHECK: 9. StatsBomb: the same without the actions at exactly 0 seconds
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY pressure_group ORDER BY seconds) AS rn,
              COUNT(*)     OVER (PARTITION BY pressure_group) AS n
    FROM sb_compare WHERE is_action = 1 AND seconds > 0)
SELECT pressure_group, n AS receipts, ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds
FROM ranked GROUP BY pressure_group;

-- CHECK: 10. StatsBomb: by type of action
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY ending, pressure_group ORDER BY seconds) AS rn,
              COUNT(*)     OVER (PARTITION BY ending, pressure_group) AS n
    FROM sb_compare WHERE is_action = 1)
SELECT ending, pressure_group, n AS receipts, ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds
FROM ranked GROUP BY ending, pressure_group;

-- CHECK: 11. StatsBomb: how receipts end (percent of all receipts in the group)
SELECT pressure_group, COUNT(*) AS receipts,
       ROUND(100.0 * AVG(is_action), 1)            AS pct_action,
       SUM(ending = 'lost ball')                   AS lost_ball,
       ROUND(100.0 * AVG(ending = 'lost ball'), 1) AS pct_lost_ball,
       ROUND(100.0 * AVG(ending = 'foul won'), 1)  AS pct_foul_won
FROM sb_compare GROUP BY pressure_group;

-- CHECK: 12. SkillCorner: could the unrated receipts change the one-touch result? (two extreme cases)
WITH t AS (
    SELECT SUM(pressure_group = 'pressured')                      AS p_all,
           SUM(pressure_group = 'pressured' AND one_touch = 1)     AS p_one,
           SUM(pressure_group = 'not pressured')                  AS f_all,
           SUM(pressure_group = 'not pressured' AND one_touch = 1) AS f_one,
           SUM(pressure_group = 'not rated')                      AS u_all,
           SUM(pressure_group = 'not rated' AND one_touch = 1)     AS u_one
    FROM sc_compare WHERE is_action = 1)
SELECT 'unrated left out (used)' AS version, ROUND(100.0 * p_one / p_all, 1) AS pct_one_touch_pressured,
       ROUND(100.0 * f_one / f_all, 1) AS pct_one_touch_not_pressured FROM t
UNION ALL SELECT 'all unrated were pressured', ROUND(100.0 * (p_one + u_one) / (p_all + u_all), 1),
       ROUND(100.0 * f_one / f_all, 1) FROM t
UNION ALL SELECT 'all unrated were not pressured', ROUND(100.0 * p_one / p_all, 1),
       ROUND(100.0 * (f_one + u_one) / (f_all + u_all), 1) FROM t;
