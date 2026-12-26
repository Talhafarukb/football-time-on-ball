-- =====================================================================
-- Stage 2, StatsBomb: one row per completed receipt, with the time to the
-- same player's next pass, shot or dribble.
--
-- StatsBomb is a list of separate events, so we must find the next action:
--   1. own_index  = the player's own next event, ignoring
--                     Carry    (it starts at the moment of receipt),
--                     Pressure (off-ball defending),
--                     Error    (only a note about another event).
--   2. stop_index = the first sign that the player no longer has the ball:
--                     a team-mate or opponent plays it, or play is stopped.
--   3. Whichever comes first decides how the receipt ended.
-- Both searches stay inside the same match, period and possession.
--
-- Without step 2, a player who loses the ball and gets it back later in the
-- same possession would be given a time that is much too long.
--
-- Opponent rows such as Duel, Block, Dribbled Past and Foul Committed do not
-- count as a stop: StatsBomb often lists them just before the player's own
-- matching event (Dispossessed, Pass, Dribble, Foul Won).
-- =====================================================================

DROP TABLE IF EXISTS sb_receipt_times;

CREATE TABLE sb_receipt_times AS
WITH receipts AS (
    SELECT *
    FROM sb_events
    WHERE event_type = 'Ball Receipt*'
      AND receipt_outcome IS NULL          -- NULL = completed
),
searched AS (
    SELECT r.*,
        (SELECT MIN(n.event_index)
         FROM sb_events n
         WHERE n.match_id = r.match_id AND n.event_index > r.event_index
           AND n.event_index < r.event_index + 200   -- speed limit only, see report check 8
           AND n.period = r.period AND n.possession = r.possession
           AND n.player_id = r.player_id
           AND n.event_type NOT IN ('Carry', 'Pressure', 'Error')
        ) AS own_index,
        (SELECT MIN(n.event_index)
         FROM sb_events n
         WHERE n.match_id = r.match_id AND n.event_index > r.event_index
           AND n.event_index < r.event_index + 200
           AND n.period = r.period AND n.possession = r.possession
           AND (   n.event_type IN ('Injury Stoppage', 'Referee Ball-Drop')
                OR (    n.player_id <> r.player_id
                    AND n.event_type IN ('Pass', 'Shot', 'Dribble', 'Carry',
                                         'Ball Receipt*', 'Ball Recovery',
                                         'Interception', 'Clearance', 'Goal Keeper')))
        ) AS stop_index
    FROM receipts r
),
decided AS (
    SELECT s.*,
        CASE
            WHEN own_index IS NULL  THEN stop_index
            WHEN stop_index IS NULL THEN own_index
            ELSE MIN(own_index, stop_index)
        END AS end_index
    FROM searched s
)
SELECT
    d.match_id,
    d.event_id,
    d.event_index,
    d.period,
    d.player_id,
    d.position,
    d.under_pressure,                      -- the flag on the receipt itself
    d.x,
    d.y,
    e.event_index AS end_index,
    e.event_type  AS end_event,
    ROUND(e.period_seconds - d.period_seconds, 3) AS seconds,
    CASE
        WHEN e.event_index IS NULL                THEN 'nothing recorded'
        WHEN e.event_type IN ('Injury Stoppage', 'Referee Ball-Drop') THEN 'play stopped'
        WHEN e.player_id <> d.player_id           THEN 'ball went to someone else'
        -- A set piece means play had stopped, so it is not the next action.
        WHEN e.event_type = 'Pass' AND e.pass_type IN
             ('Free Kick', 'Corner', 'Throw-in', 'Goal Kick', 'Kick Off')
                                                  THEN 'play stopped'
        WHEN e.event_type = 'Pass'                THEN 'pass'
        WHEN e.event_type = 'Shot'                THEN 'shot'
        WHEN e.event_type = 'Dribble'             THEN 'dribble'
        WHEN e.event_type IN ('Miscontrol', 'Dispossessed') THEN 'lost ball'
        WHEN e.event_type = 'Foul Won'            THEN 'foul won'
        WHEN e.event_type = 'Foul Committed'      THEN 'foul committed'
        ELSE 'other'
    END AS ending,
    0 AS is_action,                        -- filled in just below
    EXISTS (                               -- did the player carry the ball first?
        SELECT 1 FROM sb_events c
        WHERE c.match_id = d.match_id
          AND c.event_index > d.event_index AND c.event_index < d.end_index
          AND c.player_id = d.player_id AND c.event_type = 'Carry'
    ) AS has_carry
FROM decided d
LEFT JOIN sb_events e ON e.match_id = d.match_id AND e.event_index = d.end_index;

UPDATE sb_receipt_times SET is_action = 1 WHERE ending IN ('pass', 'shot', 'dribble');

CREATE UNIQUE INDEX idx_sb_receipt_times ON sb_receipt_times (match_id, event_index);
