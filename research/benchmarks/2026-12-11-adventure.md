# Chart benchmark (genre contains "adventure"): 2026-12-11

The top 15 of top-playing-now, top-revisited, top-trending, up-and-coming: 18 games. Public data only (Roblox's web APIs), so it shows what
games **offer**, not what sells: no revenue, conversion or retention figures exist publicly. Prices are in Robux;
spreads read p10 / p25 / **median** / p75 / p90. Made by `npm run research -- benchmark`; the rows are in the json.

## Store

| | Game passes | Developer products |
| --- | --- | --- |
| Games that sell any | 16 of 18 | 18 of 18 |
| Items per game (those that sell) | 3 / 6 / **9** / 12 / 25 | 17 / 38 / **490** / 500 / 500 |
| Median item price per game | 148 / 179 / **249** / 399 / 450 | 35 / 149 / **200** / 350 / 1,000 |
| Cheapest item per game | 50 / 79 / **99** / 120 / 209 | 1 / 3 / **15** / 20 / 50 |
| Dearest item per game | 249 / 399 / **599** / 2,000 / 3,000 | 899 / 1,000 / **3,999** / 9,999 / 1,000,000,000 |
| Price points used most (games using it) | R$299 (7), R$99 (6), R$149 (6), R$199 (6), R$399 (6), R$79 (4), R$249 (4), R$150 (3), R$450 (3), R$499 (3), R$599 (3), R$699 (3) | R$25 (10), R$100 (9), R$199 (9), R$49 (8), R$99 (8), R$79 (7), R$200 (7), R$299 (7), R$300 (7), R$350 (7), R$499 (7), R$1000 (7) |

Price bands: the share of a game's items in each band, averaged over the games (each game weighs the same).
Product counts stop at 500 (the tool's page limit), so "500" means 500 or more.

| Band (R$) | Passes | Products |
| --- | --- | --- |
| 1–49 | 2% | 23% |
| 50–99 | 16% | 14% |
| 100–199 | 31% | 13% |
| 200–399 | 29% | 16% |
| 400–799 | 17% | 13% |
| 800–1499 | 3% | 9% |
| 1500– | 3% | 12% |

What kinds of pass the top games sell (by name; a pass can count in more than one kind):

| Kind | Games selling one | Median price | Middle half |
| --- | --- | --- | --- |
| VIP | 6 of 18 | R$399 | R$300–539 |
| 2x / multiplier | 8 of 18 | R$289 | R$195–399 |
| luck | 2 of 18 | R$399 | R$299–399 |
| speed / movement | 5 of 18 | R$120 | R$99–249 |
| auto | 1 of 18 | R$79 | R$79–79 |
| storage / slots | 8 of 18 | R$299 | R$119–499 |
| skip / teleport | 2 of 18 | R$99 | R$79–99 |
| cosmetic | 4 of 18 | R$100 | R$99–149 |
| radio / music | 3 of 18 | R$129 | R$15–999 |
| admin / commands | 1 of 18 | R$699 | R$699–699 |
| starter / pack / bundle | 6 of 18 | R$329 | R$125–499 |

## Badges

17 of 18 games have badges; badges per game 2 / 5 / **22** / 65 / 130.
Win rate is Roblox's own badge figure: undocumented, roughly earners over players, and known to be rough (DevForum
threads say so). Read it as a relative funnel, not exact shares: the most-earned badge is about how many players reach
the first milestone, the median how deep the typical goal sits. Many games give a "welcome" badge, which reads near 100%.

| | Most-earned badge | Second | Median badge |
| --- | --- | --- | --- |
| Win rate (%) | 0.6 / 1.4 / **21.2** / 74.3 / 100 | 0.6 / 1.3 / **9.3** / 37.9 / 100 | 0 / 0 / **0.2** / 1.4 / 93.8 |

## Freshness and reception

| | All | Top Revisited | Up-and-Coming |
| --- | --- | --- | --- |
| Days since last update | 0 / 1 / **1** / 5 / 20 | 1 / 1 / **2** / 20 / 20 | 0 / 0 / **0** / 1 / 1 |
| Updated in the last 7 days | 15 of 18 | 3 of 4 | 4 of 4 |
| Game age (days) | 21 / 37 / **1,029** / 2,551 / 3,098 | 1,003 / 1,998 / **2,886** / 3,187 / 3,187 | 8 / 21 / **26** / 37 / 37 |
| Like ratio (%) | 63 / 87 / **92** / 93 / 96 | 91 / 92 / **92** / 96 / 96 | 63 / 82 / **87** / 94 / 94 |
| Server size | 8 / 12 / **20** / 25 / 50 | 6 / 12 / **20** / 20 / 20 | 16 / 25 / **50** / 50 / 50 |

## Games

| Game | Charts | Genre | Playing | Like | Updated | Passes (R$ min–max) | Products (R$ min–max) | Badges (top %) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Blox Fruits (994732206) | top-playing-now#1 top-revisited#2 | RPG / Action RPG | 409,994 | 92% | 2d ago | 6 (350–2700) | 440 (50–1699) | 2 (0.9%) |
| Fisch ❄️ [NORTHSTAR CRASH] (5750914919) | top-playing-now#2 top-revisited#1 | Simulation | 100,330 | 91% | 1d ago | 9 (99–399) | 500 (1–1000000000) | 65 (4.3%) |
| Bee Swarm Simulator (601130232) | top-playing-now#3 top-revisited#3 | Simulation / Incremental Simulator | 70,268 | 96% | 20d ago | 0 | 500 (25–9999999999) | 130 (0.4%) |
| Road to Area 51 (10776816185) | top-playing-now#4 top-trending#1 up-and-coming#1 | Adventure | 61,463 | 94% | 0d ago | 7 (79–399) | 450 (25–1999) | 2 (93.8%) |
| Attack on Titan Revolution (4658598196) | top-playing-now#5 | RPG / Action RPG | 31,155 | 96% | 1d ago | 12 (79–4149) | 490 (10–11999) | 14 (0.6%) |
| [🐉UPD 11 PART 1🎃] King Legacy (1451439645) | top-playing-now#6 | RPG / Action RPG | 29,160 | 92% | 17d ago | 0 | 500 (50–9999) | 2 (1.4%) |
| Driving Empire [🚨LAST DAY STAMP HUNT 🚨] (1202096104) | top-playing-now#7 | Simulation / Vehicle Sim | 27,535 | 93% | 1d ago | 8 (15–500) | 500 (1–7200) | 45 (35.4%) |
| Dead Rails (7018190066) | top-playing-now#8 | Adventure / Exploration | 25,817 | 93% | 1d ago | 4 (95–175) | 23 (1–899) | 22 (10.2%) |
| [🏞️ UPDATE] River Hunter (10774769300) | top-playing-now#9 | Adventure | 20,847 | 90% | 2d ago | 14 (99–999) | 42 (19–1000) | 0 |
| [🚂] Hideout (10774617307) | top-playing-now#10 top-trending#2 up-and-coming#2 | Adventure | 20,625 | 87% | 0d ago | 12 (150–3000) | 43 (10–1500) | 1 (100%) |
| Tower of Hell (703124385) | top-playing-now#11 | Obby & Platformer / Tower Obby | 19,736 | 74% | 7d ago | 3 (120–480) | 21 (9–1200) | 9 (1.4%) |
| Cross Country 🚗 [Road Trip] (10777975337) | top-playing-now#12 top-trending#4 up-and-coming#3 | Adventure | 19,057 | 82% | 0d ago | 10 (59–299) | 500 (3–3999) | 26 (100%) |
| 🚨BARRY'S PRISON RUN! (OBBY) (3310460039) | top-playing-now#13 | Obby & Platformer | 17,330 | 61% | 58d ago | 25 (50–2000) | 38 (20–1000) | 16 (21.2%) |
| Drill to Earth’s Core 🌎 (9796898051) | top-playing-now#14 | Adventure / Exploration | 16,743 | 92% | 4d ago | 3 (99–299) | 500 (9–9999) | 136 (53.6%) |
| a dusty trip [🪖SEASON] (5650396773) | top-playing-now#15 | Adventure | 16,497 | 90% | 5d ago | 36 (99–699) | 500 (1–1000) | 105 (74.3%) |
| Wild Horse Islands (2682938349) | top-revisited#4 | Roleplay & Avatar Sim / Pet Care | 2,752 | 92% | 1d ago | 10 (209–599) | 500 (15–5549) | 79 (11.2%) |
| Unseen Liminality (9885372266) | top-trending#3 | Adventure / Exploration | 4,833 | 94% | 1d ago | 6 (79–699) | 17 (15–10000) | 27 (52.5%) |
| Make a Story! [Puzzle] (10780718533) | up-and-coming#4 | Adventure / Story | 1,355 | 63% | 1d ago | 4 (79–249) | 9 (19–89) | 5 (100%) |
