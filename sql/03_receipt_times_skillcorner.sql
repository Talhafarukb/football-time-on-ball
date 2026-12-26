-- =====================================================================
-- Stage 2, SkillCorner: one row per receipt, with the time on the ball.
--
-- One row in SkillCorner is already one player's whole possession, so we do
-- not need to search for the next action:
--   seconds = duration = first touch to last touch.
-- If end_type is pass or shot, the last touch IS that action.
--
-- SkillCorner has no "dribble" ending. A player who dribbles past someone
-- and then passes is timed up to the pass.
-- =====================================================================

DROP TABLE IF EXISTS sc_receipt_times;

CREATE TABLE sc_receipt_times AS
SELECT
    match_id,
    event_id,
    period,
    player_id,
    player_position,
    duration  AS seconds,
    one_touch,
    end_type  AS ending,
    -- 1 = the receipt led to an action we time; 0 = it ended another way
    CASE WHEN end_type IN ('pass', 'shot') THEN 1 ELSE 0 END AS is_action,
    overall_pressure_start,       -- pressure at the receipt, not later
    overall_pressure_start_id
FROM sc_receipts;

CREATE UNIQUE INDEX idx_sc_receipt_times ON sc_receipt_times (match_id, event_id);
