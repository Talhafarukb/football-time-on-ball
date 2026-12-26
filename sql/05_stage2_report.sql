-- =====================================================================
-- Stage 2 report. Read only. Pressure is NOT compared here (that is Stage 3).
-- Medians: sort the times, take the middle one (or the mean of the middle two).
-- =====================================================================

-- CHECK: 1. Every receipt has exactly one row (the two numbers must match)
SELECT 'SkillCorner' AS source, (SELECT COUNT(*) FROM sc_receipts) AS receipts,
       (SELECT COUNT(*) FROM sc_receipt_times) AS timed_rows
UNION ALL
SELECT 'StatsBomb',
       (SELECT COUNT(*) FROM sb_events WHERE event_type = 'Ball Receipt*' AND receipt_outcome IS NULL),
       (SELECT COUNT(*) FROM sb_receipt_times);

-- CHECK: 2. SkillCorner: how receipts end, one-touch and longer kept apart
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY is_action, ending, one_touch ORDER BY seconds) AS rn,
              COUNT(*)     OVER (PARTITION BY is_action, ending, one_touch) AS n
    FROM sc_receipt_times)
SELECT CASE is_action WHEN 1 THEN 'action' ELSE 'ended another way' END AS result, ending,
       CASE one_touch WHEN 1 THEN 'one-touch' ELSE 'longer' END AS touch,
       n AS receipts,
       ROUND(100.0 * n / (SELECT COUNT(*) FROM sc_receipt_times), 1) AS pct,
       ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds
FROM ranked GROUP BY is_action, ending, one_touch ORDER BY is_action DESC, receipts DESC;

-- CHECK: 3. StatsBomb: how receipts end
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY is_action, ending ORDER BY seconds) AS rn,
              COUNT(*)     OVER (PARTITION BY is_action, ending) AS n
    FROM sb_receipt_times)
SELECT CASE is_action WHEN 1 THEN 'action' ELSE 'ended another way' END AS result, ending,
       n AS receipts,
       ROUND(100.0 * n / (SELECT COUNT(*) FROM sb_receipt_times), 1) AS pct,
       ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds
FROM ranked GROUP BY is_action, ending ORDER BY is_action DESC, receipts DESC;

-- CHECK: 4. Time to act: overall medians for receipts that led to an action
WITH pooled AS (
    SELECT 'SkillCorner, one-touch' AS grp, seconds FROM sc_receipt_times WHERE is_action = 1 AND one_touch = 1
    UNION ALL SELECT 'SkillCorner, longer than one touch', seconds FROM sc_receipt_times WHERE is_action = 1 AND one_touch = 0
    UNION ALL SELECT 'SkillCorner, all', seconds FROM sc_receipt_times WHERE is_action = 1
    UNION ALL SELECT 'StatsBomb, all', seconds FROM sb_receipt_times WHERE is_action = 1),
ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY grp ORDER BY seconds) AS rn, COUNT(*) OVER (PARTITION BY grp) AS n
    FROM pooled)
SELECT grp, n AS receipts,
       ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds,
       MAX(seconds) AS longest
FROM ranked GROUP BY grp ORDER BY grp;

-- CHECK: 5. StatsBomb has no one-touch flag. Actions with and without a carry first
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY has_carry ORDER BY seconds) AS rn, COUNT(*) OVER (PARTITION BY has_carry) AS n
    FROM sb_receipt_times WHERE is_action = 1)
SELECT CASE has_carry WHEN 1 THEN 'carry first' ELSE 'no carry' END AS actions, n AS receipts,
       ROUND(100.0 * n / SUM(n) OVER (), 1) AS pct, median_seconds, exactly_zero, over_1_second
FROM (SELECT has_carry, MAX(n) AS n,
             ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN seconds END), 2) AS median_seconds,
             SUM(seconds = 0) AS exactly_zero, SUM(seconds > 1) AS over_1_second
      FROM ranked GROUP BY has_carry);

-- CHECK: 6. StatsBomb: which events are behind the small groups
SELECT ending, end_event, COUNT(*) AS receipts FROM sb_receipt_times
WHERE ending IN ('ball went to someone else', 'play stopped', 'nothing recorded', 'other')
GROUP BY ending, end_event ORDER BY receipts DESC;

-- CHECK: 7. Impossible values (all should be 0)
SELECT (SELECT COUNT(*) FROM sc_receipt_times WHERE seconds < 0 OR seconds IS NULL) AS sc_negative_or_missing,
       (SELECT COUNT(*) FROM sb_receipt_times WHERE seconds < 0) AS sb_negative,
       (SELECT COUNT(*) FROM sb_receipt_times WHERE is_action = 1 AND seconds IS NULL) AS sb_action_without_time;

-- CHECK: 8. StatsBomb: most events we had to look ahead (the search limit is 200)
SELECT MAX(end_index - event_index) AS furthest_event FROM sb_receipt_times;

-- CHECK: 9. SkillCorner: share of passes and shots made within 1.5 seconds (one-touch included)
SELECT COUNT(*) AS actions, SUM(seconds <= 1.5) AS within_1_5_seconds,
       ROUND(100.0 * AVG(seconds <= 1.5), 1) AS pct
FROM sc_receipt_times WHERE is_action = 1;
