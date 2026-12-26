"""Stage 2: pick 10 receipts at random and show their RAW rows for checking by hand.

The examples come from the database, but the rows shown are read again from the
providers' original files. The random seed is fixed, so everyone gets the same 10.

Run:  python src/make_hand_check.py
"""
import csv
import random
import sqlite3

from download_data import RAW, ROOT, read_json

DB = ROOT / "data" / "football.db"
SEED = 2024

# One example of each kind, so that rare endings are checked too.
SKILLCORNER_KINDS = ["ending='pass' AND one_touch=0", "ending='shot' AND one_touch=0",
                     "ending='pass' AND one_touch=1", "ending='possession_loss' AND one_touch=0"]
STATSBOMB_KINDS = ["ending='pass' AND has_carry=1", "ending='pass' AND has_carry=0",
                   "ending='shot'", "ending='dribble'", "ending='lost ball'", "ending='foul won'"]


def pick(con, rng, table, key, kind):
    rows = con.execute(f"SELECT match_id, {key}, ending, seconds FROM {table} "
                       f"WHERE {kind} ORDER BY match_id, {key}").fetchall()
    return rng.choice(rows)


def skillcorner_example(con, match_id, event_id, ending, seconds):
    with open(RAW / "skillcorner" / f"{match_id}_dynamic_events.csv", encoding="utf-8") as f:
        r = next(row for row in csv.DictReader(f) if row["event_id"] == event_id)
    home, away = con.execute("SELECT home_team, away_team FROM sc_matches WHERE match_id=?", (match_id,)).fetchone()
    return [f"SkillCorner: {r['player_name']}, {home} v {away}, half {r['period']}", "",
            "| raw column | value |", "|---|---|",
            *[f"| {c} | {r[c]} |" for c in ("start_type", "end_type", "one_touch", "time_start",
                                            "time_end", "frame_start", "frame_end", "duration")], "",
            f"By hand: ({r['frame_end']} - {r['frame_start']}) / 10 = ______ seconds", "",
            f"Code says: **{ending}, {seconds} seconds**"]


def statsbomb_example(con, match_id, event_index, ending, seconds):
    events = read_json(RAW / "statsbomb" / "events" / f"{match_id}.json")
    start = next(i for i, e in enumerate(events) if e["index"] == event_index)
    home, away = con.execute("SELECT home_team, away_team FROM sb_matches WHERE match_id=?", (match_id,)).fetchone()
    first = events[start]
    lines = [f"StatsBomb: {first['player']['name']}, {home} v {away}, period {first['period']}", "",
             "| index | time | possession | player | event |", "|---|---|---|---|---|"]
    for e in events[start:start + 7]:
        name = e.get("player", {}).get("name", "-")
        mark = "**" if name == first["player"]["name"] else ""
        lines.append(f"| {e['index']} | {e['timestamp']} | {e['possession']} | {mark}{name}{mark} | {e['type']['name']} |")
    return lines + ["", "By hand: time of the deciding row - time of the first row = ______ seconds", "",
                    f"Code says: **{ending}, {seconds} seconds**"]


def main():
    con = sqlite3.connect(DB)
    rng = random.Random(SEED)
    out = ["# Stage 2: ten receipts to check by hand", "",
           "Chosen at random (fixed seed), one of each kind. All rows come from the original files.",
           "For StatsBomb, the first row is the receipt. Follow the bold player, skip Carry and Pressure,",
           "and find that player's next event.", ""]
    examples = [skillcorner_example(con, *pick(con, rng, "sc_receipt_times", "event_id", k)) for k in SKILLCORNER_KINDS]
    examples += [statsbomb_example(con, *pick(con, rng, "sb_receipt_times", "event_index", k)) for k in STATSBOMB_KINDS]
    for number, lines in enumerate(examples, start=1):
        out += [f"## {number}. {lines[0]}", *lines[1:], ""]
    con.close()
    (ROOT / "outputs" / "stage2_hand_check.md").write_text("\n".join(out), encoding="utf-8")
    print("Saved outputs/stage2_hand_check.md")


if __name__ == "__main__":
    main()
