"""Extra charts and a one-page report for coaches.

Every number, in the charts and in the text, is read from the database.
Main data: SkillCorner, 20 A-League matches (2024/25).

Run:  python src/make_report.py
"""
import sqlite3

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap
from matplotlib.patches import Circle, Rectangle
import pandas as pd

from download_data import ROOT

DB = ROOT / "data" / "football.db"
OUT = ROOT / "outputs"

BLUE, GREY, NAVY = "#257de0", "#b4b4b4", "#0e3d7e"      # blue = under pressure, grey = not
INK, SOFT, LINE = "#191919", "#666666", "#d0d0d0"
BLUES = LinearSegmentedColormap.from_list("blues", ["#cce3fd", "#84b9f3", "#338ced", "#1757ac"])
plt.rcParams["font.family"] = ["Segoe UI", "Arial", "DejaVu Sans"]

POSITIONS = ["Goalkeeper", "Centre-back", "Full-back", "Midfielder", "Wide attacker", "Centre-forward"]
THIRDS = {"1 defensive": "Defensive third", "2 middle": "Middle third", "3 attacking": "Attacking third"}
LEVELS = ["None", "Low", "Medium", "High", "Very high"]


def load() -> dict:
    con = sqlite3.connect(DB)
    results = pd.read_sql_query(
        "SELECT * FROM like_results JOIN like_intervals USING (source, comparison, grp) "
        "WHERE source = 'SkillCorner'", con)
    levels = pd.read_sql_query(
        "SELECT overall_pressure_start_id AS level, COUNT(*) AS receipts, "
        "100.0 * AVG(ending = 'possession_loss') AS lost_pct "
        "FROM sc_compare WHERE level IS NOT NULL GROUP BY level ORDER BY level", con)
    receipts, matches = con.execute(
        "SELECT COUNT(*), COUNT(DISTINCT match_id) FROM like_rows WHERE source = 'SkillCorner'").fetchone()
    con.close()
    tables = {name: part.set_index("grp") for name, part in results.groupby("comparison")}
    return {"tables": tables, "levels": levels, "receipts": receipts, "matches": matches}


# ---------- Drawing. Each function draws on a given axis, so the same
# ---------- chart can stand alone or sit inside the report.

def bare(ax, keep="bottom"):
    for side in ("top", "right", "left", "bottom"):
        ax.spines[side].set_visible(side == keep)
        ax.spines[side].set_color(LINE)
    ax.tick_params(length=0, colors=INK)


def lost_by_level(ax, d, size):
    values = d["levels"]["lost_pct"]
    ax.bar(range(5), values, 0.55, color=[GREY, GREY, BLUE, BLUE, BLUE])
    for i, value in enumerate(values):
        ax.text(i, value + 0.7, f"{value:.0f}%", ha="center", va="bottom", fontsize=size + 2,
                fontweight="bold", color=INK)
    ax.set_xticks(range(5), LEVELS, fontsize=size)
    ax.set_xlabel("Pressure when the ball arrives", fontsize=size, color=SOFT, labelpad=5)
    ax.set_yticks([])
    ax.set_ylim(0, values.max() * 1.15)
    bare(ax)


def one_touch_by_position(ax, d, size):
    t = d["tables"]["position"].loc[POSITIONS]
    for i, (_, row) in enumerate(t.iterrows()):
        for shift, column, colour in ((-0.19, "quick_pct_pressured", BLUE), (0.19, "quick_pct_not", GREY)):
            ax.barh(i + shift, row[column], 0.35, color=colour)
            ax.text(row[column] + 0.8, i + shift, f"{row[column]:.0f}%", va="center", fontsize=size,
                    color=INK if colour == BLUE else SOFT, fontweight="bold" if colour == BLUE else "normal")
    ax.set_yticks(range(len(POSITIONS)), POSITIONS, fontsize=size)
    ax.invert_yaxis()
    ax.set_xticks([])
    ax.set_xlim(0, t["quick_pct_pressured"].max() * 1.13)
    bare(ax, keep="left")


def time_by_third(ax, d, size):
    t = d["tables"]["third"].loc[list(THIRDS)]
    for i, (_, row) in enumerate(t.iterrows()):
        for shift, column, colour in ((-0.155, "median_not", GREY), (0.155, "median_pressured", BLUE)):
            ax.bar(i + shift, row[column], 0.29, color=colour)
            ax.text(i + shift, row[column] + 0.03, f"{row[column]:.1f}s", ha="center", va="bottom", fontsize=size + 1,
                    color=INK if colour == BLUE else SOFT, fontweight="bold" if colour == BLUE else "normal")
    ax.set_xticks(range(3), THIRDS.values(), fontsize=size)
    ax.set_yticks([])
    ax.set_ylim(0, t[["median_not", "median_pressured"]].max().max() * 1.15)
    bare(ax)


def lost_ball_map(ax, d, size):
    """Pitch in metres (105 x 68), attacking to the right, left wing at the top."""
    t = d["tables"]["zone (third + lane)"]
    xs = [-52.5, -17.5, 17.5, 52.5]
    ys = [34, 20.16, 9.16, -9.16, -20.16, -34]           # same lane edges as the data
    lanes = ["1 wide left", "2 half-space left", "3 centre", "4 half-space right", "5 wide right"]
    values = t["lost_pct_pressured"]
    low, high = values.min(), values.max()
    for i, third in enumerate(THIRDS):
        for j, lane in enumerate(lanes):
            value = values[f"{third} | {lane}"]
            level = (value - low) / (high - low)
            ax.add_patch(Rectangle((xs[i], ys[j + 1]), xs[i + 1] - xs[i], ys[j] - ys[j + 1],
                                   facecolor=BLUES(level), edgecolor="white", lw=2))
            ax.text((xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2, f"{value:.0f}%", ha="center", va="center",
                    fontsize=size + 3, fontweight="bold", color="white" if level > 0.55 else INK, zorder=5,
                    bbox={"facecolor": BLUES(level), "edgecolor": "none", "pad": 1.5})  # hides lines behind the number
    marks = {"fill": False, "edgecolor": "white", "lw": 1, "alpha": 0.75, "zorder": 3}
    for side in (-1, 1):
        ax.add_patch(Rectangle((side * 52.5, -20.16), -side * 16.5, 40.32, **marks))
        ax.add_patch(Rectangle((side * 52.5, -9.16), -side * 5.5, 18.32, **marks))
        ax.add_patch(Rectangle((side * 52.5, -3.66), side * 1.8, 7.32, fill=False, edgecolor=SOFT, lw=1))
    ax.add_patch(Circle((0, 0), 9.15, **marks))
    ax.plot([0, 0], [-34, 34], color="white", lw=1, alpha=0.75)
    ax.annotate("", xy=(22, -38.5), xytext=(-22, -38.5), arrowprops={"arrowstyle": "->", "color": SOFT, "lw": 1.2})
    ax.text(-24, -38.5, "Own goal", ha="right", va="center", fontsize=size - 0.5, color=SOFT)
    ax.text(24, -38.5, "Opponent's goal", ha="left", va="center", fontsize=size - 0.5, color=SOFT)
    ax.set_xlim(-55, 55)
    ax.set_ylim(-41.5, 35)
    ax.set_aspect("equal")
    ax.axis("off")


def key(fig, x, y, size):
    """Colour key: grey and blue squares with their names."""
    handles = [Rectangle((0, 0), 1, 1, color=GREY), Rectangle((0, 0), 1, 1, color=BLUE)]
    fig.legend(handles, ["Not under pressure", "Under pressure"], loc="center left", bbox_to_anchor=(x, y),
               ncols=2, frameon=False, fontsize=size, labelcolor=INK, handlelength=1, handleheight=1, borderpad=0)


# ---------- Single charts ----------------------------------------------

def single(d, name, draw, title, subtitle, note="", with_key=False, box=(0.06, 0.16, 0.88, 0.58)):
    fig = plt.figure(figsize=(9, 5.8), dpi=200)
    draw(fig.add_axes(box), d, 13)
    fig.text(0.06, 0.935, title, fontsize=19, fontweight="bold", color=INK, va="center")
    fig.text(0.06, 0.875, subtitle, fontsize=12.5, color=SOFT, va="center")
    if with_key:
        key(fig, 0.055, 0.81, 12.5)
    source = f"{d['receipts']:,} receipts in {d['matches']} A-League matches, 2024/25. Data: SkillCorner. A link, not a cause."
    fig.text(0.06, 0.045, (note + "\n" if note else "") + source, fontsize=9.5, color=SOFT, va="center", linespacing=1.5)
    fig.savefig(OUT / name, facecolor="white")
    plt.close(fig)


# ---------- The one-page report ----------------------------------------

def report(d):
    total = d["tables"]["overall"].loc["all receipts"]
    own = d["tables"]["third"].loc["1 defensive"]
    fig = plt.figure(figsize=(8.27, 11.69), dpi=200)      # A4
    left, right = 0.065, 0.935

    fig.text(left, 0.963, "COACH BRIEFING", fontsize=9.5, fontweight="bold", color=BLUE, va="center")
    fig.text(left, 0.937, "Receiving the ball under pressure", fontsize=23, fontweight="bold", color=INK, va="center")
    fig.text(left, 0.909, "Under pressure, players go one-touch far more often, and they lose the ball more often.",
             fontsize=11.5, color=INK, va="center")

    tiles = (
        (f"{total.quick_pct_pressured:.0f}%", "of passes and shots are one-touch",
         f"under pressure, {total.quick_pct_not:.0f}% without"),
        (f"{total.lost_pct_pressured:.0f}%", "lose it before a pass or shot",
         f"under pressure, {total.lost_pct_not:.0f}% without"),
        (f"{own.median_pressured:.1f}s", "on the ball in their own third*",
         f"under pressure, {own.median_not:.1f}s without"),
    )
    for i, (big, what, compare) in enumerate(tiles):
        x = left + i * 0.297
        fig.add_artist(Rectangle((x, 0.810), 0.276, 0.080, transform=fig.transFigure, facecolor="#f2f6fb", edgecolor="none"))
        fig.text(x + 0.012, 0.863, big, fontsize=23, fontweight="bold", color=INK, va="center")
        fig.text(x + 0.012, 0.838, what, fontsize=9.3, color=INK, va="center")
        fig.text(x + 0.012, 0.820, compare, fontsize=9.3, color=SOFT, va="center")

    def heading(x, y, title, subtitle):
        fig.text(x, y, title, fontsize=11, fontweight="bold", color=INK, va="center")
        fig.text(x, y - 0.0155, subtitle, fontsize=8.6, color=SOFT, va="center")

    middle = 0.525
    fig.text(left, 0.788, "WHAT THE DATA SHOWS", fontsize=9.5, fontweight="bold", color=BLUE, va="center")
    heading(left, 0.765, "More pressure, more lost balls", "Lost before a pass or shot, by pressure level")
    lost_by_level(fig.add_axes((left, 0.614, 0.40, 0.122)), d, 8.5)
    heading(middle, 0.765, "The wide left areas lose most", "Lost before a pass or shot, under pressure")
    lost_ball_map(fig.add_axes((middle, 0.573, right - middle, 0.168)), d, 7.8)

    heading(left, 0.550, "Every position goes one-touch more", "Share of passes and shots played with one touch")
    one_touch_by_position(fig.add_axes((left + 0.105, 0.361, 0.30, 0.165)), d, 8.5)
    heading(middle, 0.550, "Only clearly quicker in their own third*", "Typical time on the ball, more than one touch")
    time_by_third(fig.add_axes((middle, 0.378, right - middle, 0.140)), d, 8.5)
    key(fig, middle - 0.004, 0.788, 8.8)

    # Training ideas: the only dark block on the page, so it stands out below the charts.
    levels, zones = d["levels"]["lost_pct"], d["tables"]["zone (third + lane)"]["lost_pct_pressured"]
    ideas = (
        ("Give the receiver a one-touch option",
         "In build-up drills, get a team-mate free\nbefore the pass is played.",
         f"Own third: {own.quick_pct_pressured:.0f}% one-touch under pressure, {own.quick_pct_not:.0f}% without"),
        ("Look before the ball comes",
         "Ask players to know their next pass\nbefore their first touch.",
         f"All thirds: {total.quick_pct_pressured:.0f}% one-touch under pressure, {total.quick_pct_not:.0f}% without"),
        ("Support the wide player early",
         "Rehearse close support when a winger or\nfull-back receives with a defender near.",
         f"Wide left, middle third: {zones['2 middle | 1 wide left']:.0f}% lost under pressure"),
        ("Press harder as the ball arrives",
         "Time the press to arrive with the pass,\nand be ready for the one-touch ball out.",
         f"Lost balls: {levels[2]:.0f}% at medium pressure, {levels[3]:.0f}% at high"),
    )
    fig.add_artist(Rectangle((left, 0.120), right - left, 0.212, transform=fig.transFigure,
                             facecolor=NAVY, edgecolor="none"))
    fig.text(left + 0.022, 0.311, "Ideas for the training pitch", fontsize=16, fontweight="bold",
             color="white", va="center")
    for i, (title, text, why) in enumerate(ideas):
        x, y = left + 0.022 + (i % 2) * 0.428, 0.278 - (i // 2) * 0.086
        fig.text(x + 0.013, y - 0.004, str(i + 1), fontsize=13, fontweight="bold", color=NAVY, ha="center", va="center",
                 bbox={"boxstyle": "circle,pad=0.28", "facecolor": "white", "edgecolor": "none"})
        fig.text(x + 0.042, y, title, fontsize=12, fontweight="bold", color="white", va="center")
        fig.text(x + 0.042, y - 0.024, text, fontsize=9.8, color="white", va="center", linespacing=1.3)
        fig.text(x + 0.042, y - 0.048, why, fontsize=8.3, color="#b6d5f8", va="center")

    fig.text(left, 0.063,
             "Be careful: this shows a link, not a cause, and the training ideas are suggestions to test, not proven fixes. The pressure rating\n"
             "includes how hard the ball is to control, which may explain part of the one-touch gap. Small differences between zones may be\n"
             "chance. Lost balls do not include misplaced passes. *Players who took more than one touch.\n"
             f"Data: SkillCorner, {d['receipts']:,} receipts in {d['matches']} A-League matches, 2024/25. "
             "Under pressure = medium or higher as the ball arrives.",
             fontsize=8, color=SOFT, va="center", linespacing=1.5)
    fig.savefig(OUT / "coach_report.pdf", facecolor="white")
    fig.savefig(OUT / "coach_report.png", facecolor="white")
    plt.close(fig)


def check_claims(d):
    """Stop if the data no longer supports the words in the titles."""
    thirds, positions = d["tables"]["third"], d["tables"]["position"].loc[POSITIONS]
    zones = d["tables"]["zone (third + lane)"]["lost_pct_pressured"].sort_values()
    claims = {
        "more pressure, more lost balls": d["levels"]["lost_pct"].is_monotonic_increasing,
        "wide left areas lose most": set(zones.index[-2:]) == {"2 middle | 1 wide left", "3 attacking | 1 wide left"},
        "every position goes one-touch more": (positions["quick_pct_low"] > 0).all(),
        "only clearly quicker in own third": thirds.loc["1 defensive", "median_high"] < 0
                                             and (thirds.loc[["2 middle", "3 attacking"], "median_high"] >= 0).all(),
        "attackers lose the ball most": set(positions["lost_pct_pressured"].nlargest(2).index)
                                        == {"Wide attacker", "Centre-forward"},
    }
    failed = [claim for claim, true in claims.items() if not true]
    if failed:
        raise SystemExit(f"The data does not support: {failed}")


def main():
    d = load()
    check_claims(d)
    single(d, "lost_ball_by_pressure.png", lost_by_level, "The more pressure, the more often the ball is lost",
           "Receipts where the player lost the ball before a pass or shot",
           "Blue = the levels we call \"under pressure\". Misplaced passes are not included.", box=(0.06, 0.21, 0.88, 0.58))
    single(d, "lost_ball_pitch_map.png", lost_ball_map, "Under pressure, the wide left areas lose the ball most",
           "Receipts under pressure where the player lost the ball before a pass or shot",
           "Misplaced passes are not included. Small differences between zones may be chance.", box=(0.06, 0.10, 0.88, 0.74))
    single(d, "one_touch_by_position.png", one_touch_by_position, "Every position goes one-touch more under pressure",
           "Passes and shots played with one touch after receiving a pass", with_key=True, box=(0.21, 0.10, 0.73, 0.66))
    single(d, "time_by_third.png", time_by_third, "Players are clearly quicker only in their own third",
           "Typical (median) time on the ball, for players who take more than one touch",
           "The middle and attacking thirds show no clear drop in time.", with_key=True)
    report(d)
    print("Saved 4 charts and coach_report.pdf")


if __name__ == "__main__":
    main()
