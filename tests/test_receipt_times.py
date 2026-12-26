"""Tests for the time calculation.

Each test writes a tiny invented match into an empty database, runs the REAL
.sql files on it, and compares the result with an answer worked out by hand.

Run:  python -m unittest discover tests -v
"""
import sqlite3
import unittest
from pathlib import Path

SQL = Path(__file__).resolve().parents[1] / "sql"
ANNA, BEA, OPPONENT = 1, 2, 9


def run_file(con, name):
    con.executescript((SQL / name).read_text(encoding="utf-8"))


def empty_database():
    con = sqlite3.connect(":memory:")
    run_file(con, "01_schema.sql")
    run_file(con, "01b_indexes_and_views.sql")
    return con


def statsbomb(*events):
    """Each event: (seconds, player, type, extra columns). Returns the timed receipts."""
    con = empty_database()
    for index, (seconds, player, event_type, *extra) in enumerate(events, start=1):
        row = {"event_id": f"e{index}", "match_id": 1, "event_index": index, "period": 1,
               "timestamp": "", "period_seconds": seconds, "event_type": event_type,
               "possession": 1, "player_id": player, "under_pressure": 0}
        row.update(extra[0] if extra else {})
        con.execute(f"INSERT INTO sb_events ({', '.join(row)}) VALUES ({', '.join('?' * len(row))})",
                    list(row.values()))
    run_file(con, "04_receipt_times_statsbomb.sql")
    return con.execute("SELECT ending, seconds, is_action, under_pressure, has_carry "
                       "FROM sb_receipt_times ORDER BY event_index").fetchall()


RECEIPT = "Ball Receipt*"


class StatsBombTimes(unittest.TestCase):
    def test_receipt_then_pass(self):
        self.assertEqual(statsbomb((10.0, ANNA, RECEIPT), (12.5, ANNA, "Pass")),
                         [("pass", 2.5, 1, 0, 0)])

    def test_shot_and_dribble_are_actions(self):
        for event, ending in (("Shot", "shot"), ("Dribble", "dribble")):
            with self.subTest(event):
                result = statsbomb((10.0, ANNA, RECEIPT), (11.0, ANNA, event))
                self.assertEqual(result[0][:3], (ending, 1.0, 1))

    def test_carry_is_not_the_action(self):
        result = statsbomb((10.0, ANNA, RECEIPT), (10.0, ANNA, "Carry"), (13.0, ANNA, "Pass"))
        self.assertEqual(result, [("pass", 3.0, 1, 0, 1)])

    def test_lost_ball_is_reported_separately(self):
        for event in ("Miscontrol", "Dispossessed"):
            with self.subTest(event):
                result = statsbomb((10.0, ANNA, RECEIPT), (11.0, ANNA, event), (14.0, ANNA, "Pass"))
                self.assertEqual(result[0][:3], ("lost ball", 1.0, 0))

    def test_foul_then_own_free_kick_is_not_an_action(self):
        result = statsbomb((10.0, ANNA, RECEIPT), (11.0, OPPONENT, "Foul Committed"),
                           (11.0, ANNA, "Foul Won"), (40.0, ANNA, "Pass", {"pass_type": "Free Kick"}))
        self.assertEqual(result[0][:3], ("foul won", 1.0, 0))

    def test_set_piece_alone_is_not_an_action(self):
        result = statsbomb((10.0, ANNA, RECEIPT), (40.0, ANNA, "Pass", {"pass_type": "Free Kick"}))
        self.assertEqual(result[0][0], "play stopped")
        self.assertEqual(result[0][2], 0)

    def test_teammate_plays_ball_before_player_acts_again(self):
        result = statsbomb((10.0, ANNA, RECEIPT), (11.0, BEA, "Ball Recovery"), (15.0, ANNA, "Pass"))
        self.assertEqual(result[0][0], "ball went to someone else")
        self.assertEqual(result[0][2], 0)

    def test_one_two_gives_each_receipt_its_own_time(self):
        result = statsbomb((10.0, ANNA, RECEIPT), (11.0, ANNA, "Pass"), (12.0, BEA, RECEIPT),
                           (12.5, BEA, "Pass"), (13.0, ANNA, RECEIPT), (15.0, ANNA, "Shot"))
        self.assertEqual([r[:2] for r in result], [("pass", 1.0), ("pass", 0.5), ("shot", 2.0)])

    def test_opponent_row_before_the_dribble_is_ignored(self):
        result = statsbomb((10.0, ANNA, RECEIPT), (12.0, OPPONENT, "Dribbled Past"), (12.0, ANNA, "Dribble"))
        self.assertEqual(result[0][:2], ("dribble", 2.0))

    def test_other_period_or_possession_does_not_count(self):
        for change in ({"period": 2}, {"possession": 2}):
            with self.subTest(change):
                result = statsbomb((10.0, ANNA, RECEIPT), (12.0, ANNA, "Pass", change))
                self.assertEqual(result, [("nothing recorded", None, 0, 0, 0)])

    def test_incomplete_receipt_is_left_out(self):
        self.assertEqual(statsbomb((10.0, ANNA, RECEIPT, {"receipt_outcome": "Incomplete"}),
                                   (12.0, ANNA, "Pass")), [])

    def test_pressure_comes_from_the_receipt_not_the_later_event(self):
        later = statsbomb((10.0, ANNA, RECEIPT), (12.0, ANNA, "Pass", {"under_pressure": 1}))
        at_receipt = statsbomb((10.0, ANNA, RECEIPT, {"under_pressure": 1}), (12.0, ANNA, "Pass"))
        self.assertEqual((later[0][3], at_receipt[0][3]), (0, 1))


class SkillCornerTimes(unittest.TestCase):
    def timed(self, **changes):
        con = empty_database()
        row = {"match_id": 1, "event_id": "8_1", "event_type": "player_possession",
               "start_type": "pass_reception", "end_type": "pass", "duration": 1.4, "one_touch": 0}
        row.update(changes)
        con.execute(f"INSERT INTO sc_events ({', '.join(row)}) VALUES ({', '.join('?' * len(row))})",
                    list(row.values()))
        run_file(con, "03_receipt_times_skillcorner.sql")
        return con.execute("SELECT ending, seconds, is_action, one_touch FROM sc_receipt_times").fetchall()

    def test_pass_and_shot_are_actions(self):
        self.assertEqual(self.timed(), [("pass", 1.4, 1, 0)])
        self.assertEqual(self.timed(end_type="shot"), [("shot", 1.4, 1, 0)])

    def test_other_endings_are_not_actions(self):
        for ending in ("possession_loss", "foul_suffered", "clearance", "unknown"):
            with self.subTest(ending):
                self.assertEqual(self.timed(end_type=ending)[0][2], 0)

    def test_one_touch_keeps_its_flag_and_zero_time(self):
        self.assertEqual(self.timed(duration=0.0, one_touch=1), [("pass", 0.0, 1, 1)])

    def test_only_pass_receptions_are_included(self):
        self.assertEqual(self.timed(start_type="recovery"), [])
        self.assertEqual(self.timed(event_type="off_ball_run"), [])

    def test_pressure_groups_follow_the_agreed_cut_off(self):
        expected = {1: "not pressured", 2: "not pressured", 3: "pressured",
                    4: "pressured", 5: "pressured", None: "not rated"}
        con = empty_database()
        for number, level in enumerate(expected):
            con.execute("INSERT INTO sc_events (match_id, event_id, event_type, start_type, "
                        "overall_pressure_start_id) VALUES (1, ?, 'player_possession', 'pass_reception', ?)",
                        (str(number), level))
        for name in ("03_receipt_times_skillcorner.sql", "04_receipt_times_statsbomb.sql",
                     "06_pressure_groups.sql"):
            run_file(con, name)
        self.assertEqual(dict(con.execute(
            "SELECT overall_pressure_start_id, pressure_group FROM sc_compare")), expected)


if __name__ == "__main__":
    unittest.main()
