"""Stage 5: one chart for a coach.

Message: under pressure, players use one touch far more often, in every third.
Every number is read from the database. None is typed in by hand.

Run:  python src/make_chart.py
"""
import sqlite3

import matplotlib
matplotlib.use("Agg")  # draw to a file, no window needed
import matplotlib.pyplot as plt
import pandas as pd

from download_data import ROOT

DB = ROOT / "data" / "football.db"
OUTPUT = ROOT / "outputs" / "one_touch_by_third.png"

BLUE, GREY = "#257de0", "#b4b4b4"          # blue = the message, grey = comparison
INK, SOFT_INK = "#191919", "#666666"
NAMES = {"1 defensive": "Defensive third", "2 middle": "Middle third", "3 attacking": "Attacking third"}

QUERY = """
SELECT r.grp, r.quick_pct_pressured AS pressured, r.quick_pct_not AS not_pressured,
       i.quick_pct_low AS low
FROM like_results r JOIN like_intervals i USING (source, comparison, grp)
WHERE r.source = 'SkillCorner' AND r.comparison = 'third'
ORDER BY r.grp
"""
# Actions = passes and shots, the number behind the percentages.
COUNTS = """
SELECT SUM(is_action) AS actions, COUNT(DISTINCT match_id) AS matches
FROM like_rows WHERE source = 'SkillCorner'
"""


def main() -> None:
    con = sqlite3.connect(DB)
    data = pd.read_sql_query(QUERY, con)
    actions, matches = con.execute(COUNTS).fetchone()
    con.close()

    # Stop if the data no longer supports the title and the footnote.
    if list(data["grp"]) != list(NAMES) or not (data["low"] > 0).all():
        raise SystemExit("The data does not support the chart title. Check Stage 4.")

    plt.rcParams["font.family"] = ["Segoe UI", "Arial", "DejaVu Sans"]
    fig, ax = plt.subplots(figsize=(9, 5.6), dpi=200)
    fig.subplots_adjust(left=0.06, right=0.94, top=0.70, bottom=0.24)

    width, gap = 0.24, 0.012
    for offset, column, colour, label in (
        (-(width + gap) / 2, "not_pressured", GREY, "Not under pressure"),
        (+(width + gap) / 2, "pressured", BLUE, "Under pressure"),
    ):
        ax.bar(data.index + offset, data[column], width, color=colour, label=label)
        for i, value in data[column].items():
            strong = column == "pressured"
            ax.text(i + offset, value + 0.8, f"{value:.0f}%", ha="center", va="bottom",
                    fontsize=17 if strong else 14, color=INK if strong else SOFT_INK,
                    fontweight="bold" if strong else "normal")

    # Every bar has its number, so a vertical axis would only add clutter.
    ax.set_ylim(0, 43)
    ax.set_xlim(-0.55, 2.55)
    ax.set_yticks([])
    ax.set_xticks(data.index, data["grp"].map(NAMES), fontsize=14, color=INK)
    ax.tick_params(axis="x", length=0, pad=8)
    for side in ("top", "left", "right"):
        ax.spines[side].set_visible(False)
    ax.spines["bottom"].set_color("#d0d0d0")

    # Direction of attack, so nobody has to ask which goal is which.
    ax.annotate("", xy=(0.66, -0.20), xytext=(0.34, -0.20), xycoords="axes fraction",
                arrowprops={"arrowstyle": "->", "color": SOFT_INK, "lw": 1.3})
    ax.text(0.33, -0.20, "Own goal", transform=ax.transAxes, ha="right", va="center", fontsize=11, color=SOFT_INK)
    ax.text(0.67, -0.20, "Opponent's goal", transform=ax.transAxes, ha="left", va="center", fontsize=11, color=SOFT_INK)

    fig.text(0.06, 0.93, "Under pressure, players use one touch far more often",
             fontsize=20, fontweight="bold", color=INK, va="center")
    fig.text(0.06, 0.865, "Passes and shots played with one touch after receiving a pass",
             fontsize=13, color=SOFT_INK, va="center")
    fig.legend(*ax.get_legend_handles_labels(), loc="center left", bbox_to_anchor=(0.052, 0.79), ncols=2,
               frameon=False, fontsize=13, labelcolor=INK, handlelength=1, handleheight=1, borderpad=0)
    fig.text(0.06, 0.06,
             f"{actions:,} passes and shots in {matches} A-League matches, 2024/25. "
             "Pressure = medium or higher when the ball arrives.\n"
             "All three gaps are clear (95% intervals). This shows a link, not a cause. Data: SkillCorner.",
             fontsize=9.5, color=SOFT_INK, va="center", linespacing=1.5)

    fig.savefig(OUTPUT, facecolor="white")
    print(f"Saved {OUTPUT.name}\n{data.round(1).to_string(index=False)}\nactions {actions}, matches {matches}")


if __name__ == "__main__":
    main()
