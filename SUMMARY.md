# How quickly do players act after receiving the ball, and how does pressure change that?

## The answer

When players pass or shoot after receiving the ball, 62% do it within 1.5 seconds. When they are under pressure as the ball arrives, they are **much more likely to play it with one touch: 34% of passes and shots, against 10% without pressure**. If they take more than one touch, pressure goes with only a small time difference: about 0.2 seconds quicker when we compare the same positions in the same third.

![One-touch play by third](outputs/one_touch_by_third.png)

## Three findings

1. **One-touch play is far more common under pressure, everywhere on the pitch.** The gap is largest in the defensive third (38% against 8%) and smallest in the attacking third (28% against 10%).
2. **Players are quicker under pressure near their own goal, but not near the opponent's.** After more than one touch, the typical time in the defensive third is 1.2 seconds under pressure and 1.5 without. In the middle third there is no difference. In the attacking third there is no clear one.
3. **The ball is lost more often under pressure.** 14% of receipts under pressure end with the ball lost before a pass or shot, against 2% without. Misplaced passes are not included.

**Test on other data:** Euro 2024 points the same way. Players under pressure acted sooner and lost the ball more often. The time gap was much larger there, but pressure is measured differently, so only the direction can be compared.

## What a coach could do with this

These are ideas to try, not proven solutions.

- **Building from the back:** practise receiving under pressure with a one-touch option ready. The one-touch gap was largest here.
- **Pressing:** review on video what opponents do when pressed in their own third, where players acted sooner.
- **Player review:** compare a player with others in the same position and third, not with the whole team.

## Limits

- **A link, not a cause.** We matched position and third, but not the score, the type of pass or player quality.
- **How pressure is measured matters.** SkillCorner's rating includes how hard the ball is to control, which could explain part of the one-touch gap.
- **Small sample:** 20 matches from one league and season. The 3% of receipts with no pressure rating were left out.
- **Lost balls are not in the times,** only in finding 3.

*Method: 12,709 receipts from 20 A-League matches (2024/25). "Pressure" means medium or higher on SkillCorner's five-level scale when the ball arrives. Times are medians, from first to last touch. "Clear" means the 95% interval, found by resampling matches, does not include zero. Ten receipts were checked by hand.*

*Data: [SkillCorner Open Data](https://github.com/SkillCorner/opendata) and [StatsBomb Open Data](https://github.com/statsbomb/open-data). Zones: [DRILLPITCH](https://www.drillpitch.com/article-football-pitch-zones-and-passing-lanes.html).*
