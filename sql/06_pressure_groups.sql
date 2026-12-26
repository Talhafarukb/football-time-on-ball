-- =====================================================================
-- Stage 3: put each receipt into a pressure group.
--
-- We use the pressure recorded AT THE RECEIPT. Pressure on later events would
-- be unfair: a player who keeps the ball longer has more time to be pressured.
--
-- DECISION: in SkillCorner, "pressured" = medium, high or very high (3-5).
-- Receipts without a rating are labelled 'not rated' and left out of the
-- comparison. They are never counted as "not pressured".
--
-- StatsBomb has only a yes/no flag, so there is nothing to choose.
-- =====================================================================

DROP VIEW IF EXISTS sc_compare;
CREATE VIEW sc_compare AS
SELECT *,
    CASE WHEN overall_pressure_start_id IS NULL THEN 'not rated'
         WHEN overall_pressure_start_id >= 3    THEN 'pressured'
         ELSE 'not pressured' END AS pressure_group
FROM sc_receipt_times;

DROP VIEW IF EXISTS sb_compare;
CREATE VIEW sb_compare AS
SELECT *,
    CASE under_pressure WHEN 1 THEN 'pressured' ELSE 'not pressured' END AS pressure_group
FROM sb_receipt_times;
