# Chart benchmark (genre contains "simulation"): 2026-12-11

The top 15 of top-playing-now, top-revisited, top-trending, up-and-coming: 43 games. Public data only (Roblox's web APIs), so it shows what
games **offer**, not what sells: no revenue, conversion or retention figures exist publicly. Prices are in Robux;
spreads read p10 / p25 / **median** / p75 / p90. Made by `npm run research -- benchmark`; the rows are in the json.

## Store

| | Game passes | Developer products |
| --- | --- | --- |
| Games that sell any | 40 of 43 | 42 of 43 |
| Items per game (those that sell) | 3 / 5 / **9** / 12 / 20 | 10 / 25 / **440** / 500 / 500 |
| Median item price per game | 99 / 149 / **240** / 375 / 467 | 30 / 99 / **156** / 299 / 599 |
| Cheapest item per game | 20 / 49 / **99** / 149 / 299 | 3 / 5 / **10** / 19 / 39 |
| Dearest item per game | 199 / 350 / **499** / 999 / 1,999 | 499 / 899 / **2,400** / 9,999 / 9,999,999 |
| Price points used most (games using it) | R$99 (20), R$199 (20), R$149 (17), R$399 (14), R$299 (13), R$79 (11), R$49 (10), R$249 (10), R$499 (9), R$599 (7), R$799 (5), R$39 (4) | R$99 (30), R$49 (27), R$199 (25), R$299 (24), R$39 (22), R$79 (21), R$19 (20), R$149 (20), R$399 (19), R$29 (18), R$249 (17), R$499 (17) |

Price bands: the share of a game's items in each band, averaged over the games (each game weighs the same).
Product counts stop at 500 (the tool's page limit), so "500" means 500 or more.

| Band (R$) | Passes | Products |
| --- | --- | --- |
| 1–49 | 8% | 29% |
| 50–99 | 17% | 14% |
| 100–199 | 29% | 14% |
| 200–399 | 27% | 16% |
| 400–799 | 14% | 12% |
| 800–1499 | 3% | 6% |
| 1500– | 3% | 9% |

What kinds of pass the top games sell (by name; a pass can count in more than one kind):

| Kind | Games selling one | Median price | Middle half |
| --- | --- | --- | --- |
| VIP | 16 of 43 | R$249 | R$199–399 |
| 2x / multiplier | 25 of 43 | R$199 | R$149–299 |
| luck | 12 of 43 | R$279 | R$199–499 |
| speed / movement | 11 of 43 | R$240 | R$99–399 |
| auto | 6 of 43 | R$199 | R$174–299 |
| storage / slots | 13 of 43 | R$199 | R$99–399 |
| skip / teleport | 1 of 43 | R$40 | R$40–40 |
| cosmetic | 13 of 43 | R$149 | R$95–399 |
| radio / music | 1 of 43 | R$80 | R$80–80 |
| admin / commands | 2 of 43 | R$7,999 | R$249–7,999 |
| starter / pack / bundle | 11 of 43 | R$299 | R$99–399 |

## Badges

26 of 43 games have badges; badges per game 4 / 6 / **13** / 21 / 88.
Win rate is Roblox's own badge figure: undocumented, roughly earners over players, and known to be rough (DevForum
threads say so). Read it as a relative funnel, not exact shares: the most-earned badge is about how many players reach
the first milestone, the median how deep the typical goal sits. Many games give a "welcome" badge, which reads near 100%.

| | Most-earned badge | Second | Median badge |
| --- | --- | --- | --- |
| Win rate (%) | 0.4 / 2.6 / **18.1** / 61.4 / 100 | 0 / 1.2 / **2.6** / 23.1 / 100 | 0 / 0.1 / **1** / 17.2 / 46.8 |

## Freshness and reception

| | All | Top Revisited | Up-and-Coming |
| --- | --- | --- | --- |
| Days since last update | 0 / 0 / **0** / 4 / 6 | 0 / 1 / **3** / 6 / 7 | 0 / 0 / **0** / 0 / 5 |
| Updated in the last 7 days | 41 of 43 | 14 of 15 | 15 of 15 |
| Game age (days) | 23 / 28 / **83** / 829 / 1,780 | 150 / 313 / **829** / 1,780 / 2,594 | 17 / 19 / **27** / 33 / 38 |
| Like ratio (%) | 77 / 84 / **92** / 96 / 96 | 84 / 86 / **91** / 96 / 97 | 76 / 79 / **93** / 96 / 96 |
| Server size | 4 / 6 / **10** / 16 / 24 | 1 / 6 / **10** / 16 / 25 | 5 / 6 / **12** / 20 / 24 |

## Games

| Game | Charts | Genre | Playing | Like | Updated | Passes (R$ min–max) | Products (R$ min–max) | Badges (top %) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Steal An Egg (10563114921) | top-playing-now#1 top-revisited#9 | Simulation / Tycoon | 656,169 | 91% | 0d ago | 2 (299–467) | 490 (9–3499) | 8 (7.2%) |
| Snipe For Animals (10776692342) | top-playing-now#2 top-trending#1 up-and-coming#10 | Simulation / Tycoon | 157,397 | 96% | 2d ago | 2 (149–149) | 26 (14–599) | 8 (77.6%) |
| [☁️UPD] Fish It! 🐟 (6701277882) | top-playing-now#3 | Simulation / Incremental Simulator | 80,803 | 83% | 1d ago | 12 (50–999) | 350 (25–9999999) | 18 (18.1%) |
| Fisch ❄️ [NORTHSTAR CRASH] (5750914919) | top-playing-now#4 top-revisited#1 | Simulation | 73,698 | 91% | 1d ago | 9 (99–399) | 500 (1–1000000000) | 65 (4.3%) |
| Hyper Realistic Ragdoll (10773618503) | top-playing-now#5 | Simulation / Physics Sim | 67,504 | 92% | 2d ago | 26 (39–1999) | 440 (9–149) | 1 (81.8%) |
| 🎁 [FREE GIFT] Pet Simulator 99! 🎉 (3317771874) | top-playing-now#6 | Simulation / Incremental Simulator | 66,965 | 95% | 0d ago | 13 (175–3250) | 120 (60–2400) | 5 (2.5%) |
| Bee Swarm Simulator (601130232) | top-playing-now#7 top-revisited#5 | Simulation / Incremental Simulator | 64,088 | 96% | 20d ago | 0 | 500 (25–9999999999) | 130 (0.4%) |
| Steal a Brainrot (7709344486) | top-playing-now#8 top-trending#4 | Simulation / Tycoon | 63,897 | 85% | 2d ago | 3 (299–7999) | 180 (19–9999999) | 0 |
| Throw An Egg Into Space (10775691788) | top-playing-now#9 top-trending#3 up-and-coming#6 | Simulation / Tycoon | 57,999 | 95% | 0d ago | 5 (149–499) | 470 (5–2199) | 13 (25.5%) |
| Sol's RNG x Ado (5361032378) | top-playing-now#10 | Simulation / Incremental Simulator | 46,383 | 92% | 0d ago | 7 (40–499) | 490 (20–1000000000) | 88 (2.1%) |
| คนใต้เนทีฟ - Native Southerner (10775400864) | top-playing-now#11 up-and-coming#15 | Simulation | 42,871 | 96% | 0d ago | 7 (129–1499) | 350 (10–199999) | 2 (52.6%) |
| Throw Food For Animals (10766972131) | top-playing-now#12 | Simulation / Tycoon | 41,963 | 94% | 4d ago | 2 (99–175) | 500 (19–12000) | 0 |
| [❄️] Steal an Anime Pack (10701622575) | top-playing-now#13 | Simulation / Tycoon | 32,853 | 96% | 0d ago | 0 | 500 (3–3359) | 13 (12%) |
| [🎄UPD] Chop a Tree and Grow an Egg (10774649708) | top-playing-now#14 top-trending#10 | Simulation / Tycoon | 29,995 | 97% | 0d ago | 9 (199–1999) | 450 (19–1999) | 20 (51%) |
| Fling Things and People (2668101271) | top-playing-now#15 | Simulation / Physics Sim | 29,334 | 81% | 407d ago | 7 (95–460) | 6 (8–2500) | 0 |
| [🔥] Rebirth Champions: Ultimate (7178032757) | top-revisited#2 | Simulation / Incremental Simulator | 4,755 | 97% | 6d ago | 20 (79–799) | 500 (19–50000) | 5 (1.5%) |
| [UPD 7​⛩️​​] Noob Incremental (9965411707) | top-revisited#3 | Simulation / Incremental Simulator | 3,269 | 96% | 4d ago | 9 (499–699) | 490 (9–10000) | 0 |
| Collect All Pets! (3359505957) | top-revisited#4 | Simulation / Incremental Simulator | 2,689 | 93% | 3d ago | 6 (399–599) | 6 (49–499) | 123 (3%) |
| [☃️EVENT] Polish Car Driving (1393178180) | top-revisited#6 | Simulation / Vehicle Sim | 787 | 85% | 0d ago | 8 (80–399) | 21 (35–9000) | 14 (22.1%) |
| Tower Creator (3289847355) | top-revisited#7 | Simulation / Sandbox | 257 | 81% | 4d ago | 8 (20–100000000) | 17 (5–1000) | 6 (0%) |
| Car Driving Indonesia (2640407187) | top-revisited#8 | Simulation / Vehicle Sim | 5,618 | 86% | 7d ago | 10 (79–399) | 32 (10–3699) | 31 (0%) |
| (UPDATE!) West Malaysia Driving (6491043682) | top-revisited#10 | Simulation / Vehicle Sim | 756 | 91% | 0d ago | 12 (49–499) | 500 (19–2229) | 4 (45%) |
| [ELBAF] Anime Astral Simulator (10502841145) | top-revisited#11 | Simulation / Incremental Simulator | 1,950 | 96% | 2d ago | 20 (99–799) | 440 (39–4999) | 55 (2.6%) |
| [🎄UPD] Bubble Gum Simulator INFINITY (6504986360) | top-revisited#12 | Simulation / Incremental Simulator | 15,460 | 97% | 7d ago | 12 (99–374) | 490 (19–649) | 21 (17%) |
| BYBAT: Scene Builder (9063922112) | top-revisited#13 | Simulation / Sandbox | 214 | 84% | 2d ago | 11 (99–1199) | 480 (5–9999) | 18 (10.3%) |
| [2x⭐] Anime Card Collection (9362896961) | top-revisited#14 | Simulation / Incremental Simulator | 1,459 | 98% | 5d ago | 12 (199–599) | 500 (9–1999) | 0 |
| 🎄Blue Train With Friends🎄 (9655947546) | top-revisited#15 | Simulation / Vehicle Sim | 312 | 87% | 2d ago | 0 | 0 | 6 (61.4%) |
| Build an AI (10776505075) | top-trending#2 up-and-coming#1 | Simulation | 23,281 | 88% | 0d ago | 6 (99–499) | 500 (39–1999) | 0 |
| Grow Wings! (10775233577) | top-trending#5 up-and-coming#9 | Simulation | 27,873 | 96% | 0d ago | 4 (79–149) | 500 (5–1599) | 18 (100%) |
| Patrol Sim (10768372261) | top-trending#6 up-and-coming#2 | Simulation | 19,497 | 94% | 0d ago | 3 (399–999) | 16 (49–999) | 0 |
| Realistic Bike Crashes (10778887318) | top-trending#7 up-and-coming#7 | Simulation / Vehicle Sim | 15,267 | 77% | 0d ago | 9 (79–899) | 10 (49–4499) | 0 |
| Burn Every Pixel 🔥 (10776973448) | top-trending#8 up-and-coming#5 | Simulation / Incremental Simulator | 6,413 | 93% | 0d ago | 12 (12–249) | 32 (5–10000) | 7 (100%) |
| [UPD 2 🔵] Plant grass on Mars (10777472158) | top-trending#9 up-and-coming#4 | Simulation / Incremental Simulator | 6,577 | 56% | 0d ago | 3 (99–350) | 23 (1–200) | 0 |
| Steal with Spider Arms🕷️ (10776408857) | top-trending#11 | Simulation / Tycoon | 26,094 | 96% | 1d ago | 3 (190–321) | 500 (9–3150) | 0 |
| Clean a Pool!💦 (10774538332) | top-trending#12 up-and-coming#3 | Simulation / Incremental Simulator | 11,773 | 84% | 0d ago | 13 (9–199) | 25 (3–99) | 4 (74.3%) |
| 🌳 Build Outdoor Houses! (10777339959) | top-trending#13 | Simulation / Sandbox | 10,813 | 75% | 0d ago | 12 (49–349) | 21 (5–399) | 0 |
| Ragdoll Streets (10776189082) | top-trending#14 | Simulation / Physics Sim | 5,513 | 57% | 0d ago | 8 (69–799) | 500 (2–899) | 9 (100%) |
| [UPDATES!] Ability Ragdoll Testground (10775250107) | top-trending#15 | Simulation / Physics Sim | 3,351 | 86% | 0d ago | 9 (49–299) | 31 (15–499) | 0 |
| Advanced Engine Simulator (10779609311) | up-and-coming#8 | Simulation / Vehicle Sim | 3,236 | 95% | 0d ago | 6 (49–449) | 9 (10–799) | 0 |
| Build a Bike Park (10778498499) | up-and-coming#11 | Simulation / Tycoon | 4,226 | 79% | 0d ago | 2 (149–199) | 500 (2–999) | 0 |
| [🐶PETS] Flood a House (10774945867) | up-and-coming#12 | Simulation / Incremental Simulator | 11,464 | 96% | 6d ago | 9 (9–499) | 42 (5–9999) | 0 |
| Real Plane Damage [CRASH PHYSICS] (10778312932) | up-and-coming#13 | Simulation | 5,977 | 84% | 0d ago | 50 (19–1369) | 27 (19–799) | 0 |
| Realistic Train Crashing [NEW] (10777351303) | up-and-coming#14 | Simulation / Physics Sim | 3,241 | 76% | 5d ago | 5 (39–199) | 7 (4–999) | 0 |
