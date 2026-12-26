"""Stage 1a: download the raw data files.

Both providers update their files from time to time. To make sure anyone who
runs this project gets the same numbers, we download from one fixed version
("commit") of each repository instead of "the latest".

Run:  python src/download_data.py
"""
import json
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw"

# Fixed versions of each repository.
SKILLCORNER_COMMIT = "4340d274572876239c154c90bc507a9b3250a656"
STATSBOMB_COMMIT = "4b73468fc5b0f1950f9f66fada70ad3a4f9327cb"

SKILLCORNER_URL = f"https://raw.githubusercontent.com/SkillCorner/opendata/{SKILLCORNER_COMMIT}/data"
STATSBOMB_URL = f"https://raw.githubusercontent.com/statsbomb/open-data/{STATSBOMB_COMMIT}/data"

# StatsBomb ids for the men's Euro 2024.
COMPETITION_ID, SEASON_ID = 55, 282


def download(url: str, target: Path) -> None:
    """Download one file, unless we already have it."""
    if target.exists():
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(url, timeout=120) as response:
        content = response.read()
    # Write to a temporary name first, so a broken download never looks finished.
    temporary = target.with_name(target.name + ".part")
    temporary.write_bytes(content)
    temporary.replace(target)


def download_all(jobs: list[tuple[str, Path]]) -> None:
    with ThreadPoolExecutor(max_workers=6) as pool:
        list(pool.map(lambda job: download(*job), jobs))  # list() raises any error


def read_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def main() -> None:
    sc, sb = RAW / "skillcorner", RAW / "statsbomb"

    # The match lists tell us which match files to ask for.
    download(f"{SKILLCORNER_URL}/matches.json", sc / "matches.json")
    download(f"{STATSBOMB_URL}/matches/{COMPETITION_ID}/{SEASON_ID}.json", sb / "matches.json")

    jobs = []
    for match in read_json(sc / "matches.json"):
        for suffix in ("match.json", "dynamic_events.csv"):
            name = f"{match['id']}_{suffix}"
            jobs.append((f"{SKILLCORNER_URL}/matches/{match['id']}/{name}", sc / name))
    for match in read_json(sb / "matches.json"):
        for folder in ("events", "lineups"):
            name = f"{match['match_id']}.json"
            jobs.append((f"{STATSBOMB_URL}/{folder}/{name}", sb / folder / name))

    download_all(jobs)
    print(f"Ready: {len(jobs) + 2} files in {RAW}")


if __name__ == "__main__":
    main()
