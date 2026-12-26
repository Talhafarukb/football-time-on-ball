-- =====================================================================
-- Stage 4 report. Read only.
-- diff = pressured minus not pressured. [low, high] = 95% interval.
-- If an interval contains 0, there is no clear difference.
-- "time" is after more than one touch (SkillCorner) or all actions (StatsBomb).
-- "quick" is one-touch (SkillCorner) or exactly 0 seconds (StatsBomb).
-- Groups with under 30 receipts or timed actions on either side get no interval.
-- =====================================================================

-- CHECK: 1. SkillCorner: overall
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'SkillCorner' AND comparison = 'overall' ORDER BY r.grp;

-- CHECK: 2. SkillCorner: position
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'SkillCorner' AND comparison = 'position' ORDER BY r.grp;

-- CHECK: 3. SkillCorner: third
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'SkillCorner' AND comparison = 'third' ORDER BY r.grp;

-- CHECK: 4. SkillCorner: lane
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'SkillCorner' AND comparison = 'lane' ORDER BY r.grp;

-- CHECK: 5. SkillCorner: zone 14
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'SkillCorner' AND comparison = 'zone 14' ORDER BY r.grp;

-- CHECK: 6. SkillCorner: zone (third + lane)
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'SkillCorner' AND comparison = 'zone (third + lane)' ORDER BY r.grp;

-- CHECK: 7. SkillCorner: position + third
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'SkillCorner' AND comparison = 'position + third' ORDER BY r.grp;

-- CHECK: 8. StatsBomb: overall
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'StatsBomb' AND comparison = 'overall' ORDER BY r.grp;

-- CHECK: 9. StatsBomb: position
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'StatsBomb' AND comparison = 'position' ORDER BY r.grp;

-- CHECK: 10. StatsBomb: third
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'StatsBomb' AND comparison = 'third' ORDER BY r.grp;

-- CHECK: 11. StatsBomb: lane
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'StatsBomb' AND comparison = 'lane' ORDER BY r.grp;

-- CHECK: 12. StatsBomb: zone 14
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'StatsBomb' AND comparison = 'zone 14' ORDER BY r.grp;

-- CHECK: 13. StatsBomb: zone (third + lane)
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'StatsBomb' AND comparison = 'zone (third + lane)' ORDER BY r.grp;

-- CHECK: 14. StatsBomb: position + third
SELECT r.grp, timed_pressured AS n_press, timed_not AS n_not,
       ROUND(median_pressured, 2) AS sec_press, ROUND(median_not, 2) AS sec_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.2f [%+.2f, %+.2f]', median_diff, median_low, median_high) ELSE '' END AS time_diff,
       ROUND(quick_pct_pressured, 1) AS quick_press, ROUND(quick_pct_not, 1) AS quick_not,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', quick_pct_diff, quick_pct_low, quick_pct_high) ELSE '' END AS quick_diff,
       CASE enough_data WHEN 1 THEN PRINTF('%+.1f [%+.1f, %+.1f]', lost_pct_diff, lost_pct_low, lost_pct_high) ELSE '' END AS lost_diff,
       CASE enough_data WHEN 1 THEN '' ELSE 'TOO SMALL' END AS note
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE source = 'StatsBomb' AND comparison = 'position + third' ORDER BY r.grp;

-- CHECK: 15. Like for like: overall difference after matching on position AND third
SELECT source, CASE measure WHEN 'median' THEN 'time (seconds)' WHEN 'quick_pct' THEN 'quick actions (% points)'
       ELSE 'lost ball (% points)' END AS measure, cells, pressured_receipts_covered AS receipts_covered,
       PRINTF('%+.2f', difference) AS difference, PRINTF('[%+.2f, %+.2f]', low, high) AS interval_95
FROM like_adjusted ORDER BY source, measure;

-- CHECK: 16. Receipts that could not be placed in a position group (should be 0)
SELECT source, SUM(position_group = 'Unknown') AS no_position, SUM(third IS NULL OR lane IS NULL) AS no_zone
FROM like_rows GROUP BY source;

-- CHECK: 17. Is the time difference itself different in the defensive and attacking thirds?
SELECT source, PRINTF('%+.2f', defensive_diff) AS defensive, PRINTF('%+.2f', attacking_diff) AS attacking,
       PRINTF('%+.2f', gap) AS defensive_minus_attacking, PRINTF('[%+.2f, %+.2f]', low, high) AS interval_95
FROM like_thirds;
