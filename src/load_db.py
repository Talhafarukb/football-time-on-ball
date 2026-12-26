"""Stage 1b: load the raw files into one SQLite database.

The tables are defined in sql/01_schema.sql, the indexes and views in sql/01b_indexes_and_views.sql. This script only copies values
across. It does not remove rows, fill gaps or fix anything, so the checks in
sql/02_stage1_checks.sql describe the data as the providers supplied it.

Run:  python src/load_db.py
"""
import sqlite3

import pandas as pd

from download_data import RAW, ROOT, read_json

DB = ROOT / "data" / "football.db"
SC, SB = RAW / "skillcorner", RAW / "statsbomb"


def columns_of(con: sqlite3.Connection, table: str) -> list[str]:
    return [row[1] for row in con.execute(f"PRAGMA table_info({table})")]


def insert(con: sqlite3.Connection, table: str, rows: pd.DataFrame) -> None:
    """Add rows to a table. Stops with an error if a column is missing."""
    columns = columns_of(con, table)
    values = rows[columns].astype(object)
    values = values.where(values.notna(), None)  # missing values become NULL
    placeholders = ", ".join("?" for _ in columns)
    con.executemany(
        f"INSERT INTO {table} ({', '.join(columns)}) VALUES ({placeholders})",
        values.itertuples(index=False, name=None),
    )


# ---------- SkillCorner ------------------------------------------------

def load_skillcorner(con: sqlite3.Connection) -> None:
    # The raw files have 322 columns; reading only ours is much faster.
    # ("event_index" is called "index" in the raw file.)
    wanted = [c.replace("event_index", "index") for c in columns_of(con, "sc_events")]

    for listed in read_json(SC / "matches.json"):
        match_id = listed["id"]
        info = read_json(SC / f"{match_id}_match.json")

        insert(con, "sc_matches", pd.DataFrame([{
            "match_id": match_id,
            "date_time": info["date_time"],
            "home_team_id": info["home_team"]["id"],
            "home_team": info["home_team"]["short_name"],
            "away_team_id": info["away_team"]["id"],
            "away_team": info["away_team"]["short_name"],
            "home_score": info["home_team_score"],
            "away_score": info["away_team_score"],
            "pitch_length": info["pitch_length"],
            "pitch_width": info["pitch_width"],
        }]))

        insert(con, "sc_lineups", pd.DataFrame([{
            "match_id": match_id,
            "player_id": p["id"],
            "team_id": p["team_id"],
            "player_name": p["short_name"],
            "position": p["player_role"]["acronym"],
            "position_group": p["player_role"]["position_group"],
            "minutes_played": ((p["playing_time"] or {}).get("total") or {}).get("minutes_played"),
        } for p in info["players"]]))

        events = pd.read_csv(SC / f"{match_id}_dynamic_events.csv", usecols=wanted, low_memory=False)
        events = events.rename(columns={"index": "event_index"})
        insert(con, "sc_events", events)


# ---------- StatsBomb --------------------------------------------------

def name_of(event: dict, *path: str):
    """Follow a path such as pass -> outcome and return its name, or None."""
    value = event
    for key in path:
        value = value.get(key)
        if value is None:
            return None
    return value["name"]


def to_seconds(timestamp: str) -> float:
    """'00:01:02.500' -> 62.5"""
    hours, minutes, seconds = timestamp.split(":")
    return round(int(hours) * 3600 + int(minutes) * 60 + float(seconds), 3)


def statsbomb_event_row(match_id: int, e: dict) -> dict:
    x, y = (e.get("location") or [None, None])[:2]
    return {
        "event_id": e["id"],
        "match_id": match_id,
        "event_index": e["index"],
        "period": e["period"],
        "timestamp": e["timestamp"],
        "period_seconds": to_seconds(e["timestamp"]),
        "duration": e.get("duration"),
        "event_type": e["type"]["name"],
        "possession": e.get("possession"),
        "possession_team_id": e.get("possession_team", {}).get("id"),
        "play_pattern": name_of(e, "play_pattern"),
        "team_id": e.get("team", {}).get("id"),
        "player_id": e.get("player", {}).get("id"),
        "player_name": name_of(e, "player"),
        "position": name_of(e, "position"),
        "x": x,
        "y": y,
        "under_pressure": int(e.get("under_pressure", False)),
        "receipt_outcome": name_of(e, "ball_receipt", "outcome"),
        "pass_outcome": name_of(e, "pass", "outcome"),
        "pass_height": name_of(e, "pass", "height"),
        "pass_type": name_of(e, "pass", "type"),
        "dribble_outcome": name_of(e, "dribble", "outcome"),
        "shot_outcome": name_of(e, "shot", "outcome"),
    }


def load_statsbomb(con: sqlite3.Connection) -> None:
    matches = read_json(SB / "matches.json")
    insert(con, "sb_matches", pd.DataFrame([{
        "match_id": m["match_id"],
        "match_date": m["match_date"],
        "stage": m["competition_stage"]["name"],
        "home_team_id": m["home_team"]["home_team_id"],
        "home_team": m["home_team"]["home_team_name"],
        "away_team_id": m["away_team"]["away_team_id"],
        "away_team": m["away_team"]["away_team_name"],
        "home_score": m["home_score"],
        "away_score": m["away_score"],
    } for m in matches]))

    for match_id in [m["match_id"] for m in matches]:
        teams = read_json(SB / "lineups" / f"{match_id}.json")
        insert(con, "sb_lineups", pd.DataFrame([{
            "match_id": match_id,
            "player_id": p["player_id"],
            "team_id": team["team_id"],
            "player_name": p["player_name"],
            "first_position": p["positions"][0]["position"] if p["positions"] else None,
        } for team in teams for p in team["lineup"]]))

        events = read_json(SB / "events" / f"{match_id}.json")
        insert(con, "sb_events", pd.DataFrame([statsbomb_event_row(match_id, e) for e in events]))


def main() -> None:
    con = sqlite3.connect(DB)
    try:
        con.executescript((ROOT / "sql" / "01_schema.sql").read_text(encoding="utf-8"))
        con.execute("PRAGMA foreign_keys = ON")
        load_skillcorner(con)
        load_statsbomb(con)
        con.commit()  # one save at the end: all rows go in, or none do
        con.executescript((ROOT / "sql" / "01b_indexes_and_views.sql").read_text(encoding="utf-8"))
    finally:
        con.close()
    print(f"Built {DB}")


if __name__ == "__main__":
    main()
