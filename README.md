# Time on the ball: how quickly do players act, and how does pressure change that?

A small football analytics project using open data, SQL and Python.

## Main finding

**Under pressure, players are much more likely to play the ball with one touch: 34% of passes and shots, against 10% without pressure.**

If they take more than one touch, the time difference is small. Comparing the same positions in the same third, players under pressure are about 0.2 seconds quicker (95% interval: 0.10 to 0.31). This comes mainly from the defensive third. There is no clear difference in the middle or attacking third.

This is a link, not proof that pressure causes the difference.

![One-touch play by third](outputs/one_touch_by_third.png)

For the written version with three findings, read the [summary](SUMMARY.md).

## One-page report for coaches

Four charts and four training ideas on one page ([PDF version](outputs/coach_report.pdf)).

<img src="outputs/coach_report.png" alt="Coach briefing: receiving the ball under pressure" width="700">

## Data

| | Main analysis | Test |
|---|---|---|
| Provider | [SkillCorner Open Data](https://github.com/SkillCorner/opendata) | [StatsBomb Open Data](https://github.com/statsbomb/open-data) |
| Matches | 20, A-League 2024/25 | 51, men's Euro 2024 |
| Completed receipts | 12,709 | 45,338 |
| Pressure | five levels; "pressured" = medium or higher | yes / no |

The providers measure pressure differently, so only the **direction** of the result is compared. It is the same in both: players under pressure act sooner and lose the ball more often.

The raw data is not stored here. The code downloads fixed versions of both datasets, so the results do not change when the providers update their files.

## How it works

1. **Load** matches, lineups and events into SQLite, and check for missing data.
2. **Time** each completed receipt. SkillCorner: first touch to last touch. StatsBomb: receipt to the same player's next pass, shot or dribble, in the same period and possession. Lost balls, fouls and other endings are reported separately.
3. **Compare** receipts with and without pressure, using the pressure recorded at the receipt itself.
4. **Compare like with like** by position group and pitch zone, using medians and shares. The 95% intervals come from resampling whole matches 4,000 times.

Zones are three thirds, five lanes and Zone 14, based on this [guide to pitch zones](https://www.drillpitch.com/article-football-pitch-zones-and-passing-lanes.html).

## How to run it

You need Python 3.10 (the version this was tested with), an internet connection and about 400 MB of free space. A full run takes about a minute, depending on your connection and computer.

```
pip install -r requirements.txt
python run_all.py
```

To run the tests:

```
python -m unittest discover tests
```

| Folder | What is in it |
|---|---|
| [sql](sql) | The analysis, in numbered and commented files |
| [src](src) | Python for downloading, loading, resampling and the chart |
| [tests](tests) | Tests for the time calculation and the resampling |
| [outputs](outputs) | All result tables, the chart and ten examples checked by hand |

## Limitations

- **Not proof of cause.** Position and third are matched, but not the score, the type of pass or player quality.
- **The pressure rating includes how hard the ball is to control.** Difficult balls may be played first time anyway, so this could explain part of the one-touch gap.
- **Small sample.** 20 matches from one league and one season.
- **Times cover only receipts that led to an action.** Lost balls are more common under pressure (14% against 2%) and are not in the times.
- **Missing ratings.** 3% of SkillCorner receipts have no pressure rating and are left out. They are more often one-touch actions, but even in the most extreme case the gap stays large (34% against 12%).
- **Precision.** SkillCorner times are in steps of 0.1 seconds, and no receipt with more than one touch is shorter than 0.5 seconds.
- **Many small groups.** With so many zones and positions, a few differences could look clear by chance.

## Credits

Data: [SkillCorner](https://skillcorner.com) with PySport, and StatsBomb. Pressure is explained in [SkillCorner's article](https://skillcorner.com/articles/introducing-skillcorners-new-pressure-metrics).
