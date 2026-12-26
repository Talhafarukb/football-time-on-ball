"""Stage 4: 95% intervals by resampling whole matches.

Idea: we have only 20 SkillCorner matches. Would another 20 have given a
similar answer? To find out, we build a pretend dataset by drawing 20 matches
at random from our 20, WITH replacement (some appear twice, some not at all),
and calculate the result again. We do this 4,000 times. The range that holds
the middle 95% of the answers is the 95% interval.

We draw matches, not single receipts, because receipts from the same match are
alike (same teams, same day). Drawing single receipts would make the intervals
look too narrow.

Every difference is "pressured minus not pressured".

Run:  python src/bootstrap.py
"""
import sqlite3

import numpy as np
import pandas as pd

from download_data import ROOT

DB = ROOT / "data" / "football.db"
REPEATS = 4000
SEED = 2024
MIN_SAMPLE = 30   # fewer than this in either group = too small to judge


def draw_matches(n_matches: int, repeats: int, rng) -> np.ndarray:
    """How often each match appears in each pretend dataset (repeats x matches)."""
    return rng.multinomial(n_matches, np.full(n_matches, 1 / n_matches), size=repeats)


def resampled_medians(seconds, match, counts) -> np.ndarray:
    """Median of `seconds` in every pretend dataset.

    A match drawn twice counts twice. Instead of copying rows, we make a table
    of how many receipts each match has at each different time, add the drawn
    matches together, and walk up the sorted times until we reach the middle.
    """
    times, position = np.unique(np.asarray(seconds, float), return_inverse=True)
    table = np.zeros((counts.shape[1], len(times)))
    np.add.at(table, (np.asarray(match), position), 1)
    result = np.full(len(counts), np.nan)
    for start in range(0, len(counts), 500):         # in blocks, to save memory
        running = (counts[start:start + 500] @ table).cumsum(axis=1)
        total = running[:, -1]
        low = (running >= ((total + 1) // 2)[:, None]).argmax(axis=1)
        high = (running >= ((total + 2) // 2)[:, None]).argmax(axis=1)
        result[start:start + 500] = np.where(total > 0, (times[low] + times[high]) / 2, np.nan)
    return result


def resampled_shares(top, bottom, match, counts) -> np.ndarray:
    """100 * sum(top) / sum(bottom) in every pretend dataset."""
    n = counts.shape[1]
    top = counts @ np.bincount(match, top, n)
    bottom = counts @ np.bincount(match, bottom, n)
    return 100 * np.divide(top, bottom, out=np.full(len(counts), np.nan), where=bottom > 0)


def interval(values) -> tuple[float, float]:
    return tuple(np.nanpercentile(values, [2.5, 97.5]))


def group_differences(rows: pd.DataFrame, counts) -> dict[str, np.ndarray]:
    out = {}
    for pressured, part in rows.groupby("pressured"):
        timed = part[part["timed"] == 1]
        sign = 1 if pressured else -1
        for name, values in (
            ("median", resampled_medians(timed["seconds"], timed["m"], counts)),
            ("quick_pct", resampled_shares(part["quick"], part["is_action"], part["m"], counts)),
            ("lost_pct", resampled_shares(part["lost"], np.ones(len(part)), part["m"], counts)),
        ):
            out[name] = out.get(name, 0) + sign * values
    return out


def like_for_like(cells: pd.DataFrame, draws: dict, measure: str) -> dict:
    """One overall difference after matching on position AND third.

    We take the difference inside each position + third cell, then average the
    cells, giving more weight to cells with more pressured receipts.
    """
    weights = cells["receipts_pressured"].to_numpy(float)
    point = np.average(cells[f"{measure}_pressured"] - cells[f"{measure}_not"], weights=weights)
    table = np.array([draws[grp][measure] for grp in cells["grp"]])
    usable = ~np.isnan(table)
    values = (np.where(usable, table, 0) * weights[:, None]).sum(0) / (usable * weights[:, None]).sum(0)
    low, high = interval(values)
    return {"difference": point, "low": low, "high": high}


def main() -> None:
    con = sqlite3.connect(DB)
    results = pd.read_sql_query("SELECT * FROM like_results", con)
    groups = pd.read_sql_query("SELECT source, comparison, grp, match_id, pressured, seconds, "
                               "is_action, timed, quick, lost FROM like_groups", con)
    rng = np.random.default_rng(SEED)
    output, adjusted, thirds = [], [], []

    for source, data in groups.groupby("source"):
        codes, matches = pd.factorize(data["match_id"], sort=True)
        data = data.assign(m=codes)
        counts = draw_matches(len(matches), REPEATS, rng)
        draws_by_group, draws_by_third = {}, {}
        for (comparison, grp), rows in data.groupby(["comparison", "grp"]):
            point = results[(results.source == source) & (results.comparison == comparison)
                            & (results.grp == grp)].iloc[0]
            row = {"source": source, "comparison": comparison, "grp": grp}
            sizes = point[["receipts_pressured", "receipts_not", "timed_pressured", "timed_not"]]
            row["enough_data"] = int(sizes.astype(float).fillna(0).min() >= MIN_SAMPLE)
            if row["enough_data"]:
                draws = group_differences(rows, counts)
                if comparison == "position + third":
                    draws_by_group[grp] = draws
                if comparison == "third":
                    draws_by_third[grp] = draws["median"]
                for name, values in draws.items():
                    row[f"{name}_diff"] = point[f"{name}_pressured"] - point[f"{name}_not"]
                    row[f"{name}_low"], row[f"{name}_high"] = interval(values)
            output.append(row)

        # Is the time difference itself different in the first and last third?
        # Same pretend datasets on both sides, so we can subtract them directly.
        own = results[(results.source == source) & (results.comparison == "third")].set_index("grp")
        gap = own["median_pressured"] - own["median_not"]
        low, high = interval(draws_by_third["1 defensive"] - draws_by_third["3 attacking"])
        thirds.append({"source": source, "defensive_diff": gap["1 defensive"],
                       "attacking_diff": gap["3 attacking"],
                       "gap": gap["1 defensive"] - gap["3 attacking"], "low": low, "high": high})

        cells = results[(results.source == source) & (results.comparison == "position + third")
                        & results.grp.isin(list(draws_by_group))]
        for measure in ("median", "quick_pct", "lost_pct"):
            adjusted.append({"source": source, "measure": measure, "cells": len(cells),
                             "pressured_receipts_covered": int(cells.receipts_pressured.sum()),
                             **like_for_like(cells, draws_by_group, measure)})

    pd.DataFrame(output).to_sql("like_intervals", con, if_exists="replace", index=False)
    pd.DataFrame(adjusted).to_sql("like_adjusted", con, if_exists="replace", index=False)
    pd.DataFrame(thirds).to_sql("like_thirds", con, if_exists="replace", index=False)
    con.commit()
    con.close()
    print(f"Done: {REPEATS} resamples per dataset")


if __name__ == "__main__":
    main()
