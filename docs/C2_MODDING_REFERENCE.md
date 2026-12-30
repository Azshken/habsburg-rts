# Cossacks II modding reference

Reference only. `GAME_MECHANICS.md` decides what gets built.
**(data)** = value read from the source. **(reading)** = my interpretation of a parameter name or number, not confirmed.

## Where the original keeps its settings
| File | Holds |
|---|---|
| `UnitsMD/*.MD` ("Monster Description") | per unit and building stats. `AusMus.MD` = Austrian fusilier |
| `*.nds` | nation rosters, upgrades, formation requirements |
| `Data/EngineSettings.xml` | game speed, morale, fatigue, roads, AI, capture |
| `dip.xml` files | village and resource setup |

- Steam Battle for Europe (1.3) files are not packed, so any text editor opens them. Back up the folder first.
- Editor: in the main menu, hold Ctrl and click the "Main Menu" text. P opens unit placement.

## Austrian fusilier, `AusMus.MD` (data, from a 2011 forum post)
Weapon index: 0 = melee, 1 = musket.

| Parameter | Value | Meaning |
|---|---|---|
| `LIFE` | 100 | health per man |
| `DAMAGE 0` / `DAMAGE 1` | 12 / 100 | melee / musket |
| `ATTACK_RADIUS 0` | 0 to 80 | melee reach, game units |
| `ATTACK_RADIUS 1` | 0 to 900 | musket range |
| `DET_RADIUS 1` | 0 to 7000 | detection range for weapon 1 (reading) |
| `SEARCH_ENEMY_RADIUS` | 900 | looks for targets |
| `ATTACK_PAUSE 1` | 800 | reload, in game frames |
| `DAMAGEDEC 1` | 400 | distance at which damage falloff reaches its last stage |
| `ATTPREVIEW2` / `ATTPREVIEW1` | 200 / 450 | fire zone borders (reading) |
| `RAZBROS` | 150 | shot scatter (reading) |
| `FEARSTART` | 40 | base morale (reading; matches fan stats) |
| `STANDGROUND`, `STANDGROUNDTIME` | 10 | can stand ground, time to do so; unit unknown |
| `SKILLDAMAGEFORMBONUS` | 5 | damage bonus in formation (reading) |
| `SPEEDSCALEONTREES` | 60 | speed in forest, percent (reading) |
| `TIREDCHANGE #ATTACK3` | 50 | percent change when tired; exact effect unknown |
| `UNITRADIUS` | 8 | body size |
| `RASTRATA_NA_VISTREL ... COAL` | 5 | coal per shot |
| `PRICE` | 20 food, 5 iron | cost per man |
| `RESCONSUMER FOOD` | 8 | food upkeep (reading) |

### Fear weights
| `FEARFACTOR` type | Source of fear | Fusilier value |
|---|---|---|
| 3 | cavalry | 56 |
| 2 | gunfire | 28 |
| 1 | close combat | 14 |
| 0 | crowd | 1 |

`FEARRADIUS` is 255 for all four. The type names come from a mod page for a related GSC game, so treat them as (reading). If right, cavalry frightens twice as much as gunfire.

## Morale build-up (fan stats, expansion 1.3)
base 40 + full squad 25 + officer, drummer, flag bearer 30 = **95**. A squad flees at 30.
This agrees with our rule: 65 base (40 + 25) + 10 per command figure.

## Engine settings (names from the modding site; most values not published)
| Setting | Value | Use for us |
|---|---|---|
| `DisbandFormationLimit` | 30 | rout threshold |
| `DefaultGameSpeedForCampaign` / `Skirmish` | 50 / 40 | campaign runs faster |
| `CannonAddShotDistPer100Height` | 200 | hills extend artillery range |
| `AllowTiring`, `RestFrequency` | on/off, interval | fatigue and rest stops |
| `MoraleType` | Cossacks2 or Rome | morale model is switchable |
| `AttackRange...1/2/3` colors | three sets | three fire zones |
| `BrigadeAlarmDist1/2/3` | | AI: notice, ready, fire distances (reading) |
| `CaptureOnlyWithFormations`, `DefendOnlyWithFormations` | toggles | village rules |
| `DontUseRoads`, `MinDistForLineFormations` | | road marching |

## Villages
- (data) A village is a main building (peasants and guards come out) linked to resource buildings.
- (data) Neutral owner is 7; players are 0 to 6.
- (data) `COPMaxAmount` = guards: 30, or 60 for a large village. `COPID` picks the guard unit; cavalry needs 45 to form.
- (data) `PeonID`, `PeonMaxAmount`, `MaxResAmount`, `ObozID` (pack horse) set workers, limits and transport.

## Converting to our game (proposal)
Take musket range 900 units = our 200 m, so 4.5 units = 1 m.

| Item | Original | Ours |
|---|---|---|
| Close zone | 0 to 200 | 0 to 45 m |
| Middle zone | 200 to 450 | 45 to 100 m |
| Far zone | 450 to 900 | 100 to 200 m |
| Falloff floor | 400 | about 90 m |
| Reload | 800 frames | 15 s (already used) |
| Forest speed | 60 | 60% |

Damage per zone is still unknown.

## Not found
Fear-to-morale formula, regeneration, rally rules, stamina rates, damage per zone, charge bonus. One modding page (parameters A to C) needs a login.

## Excluded on purpose
The CossacksWorld "Formations" page (`/index/0-95`) describes Cossacks 1 (17th century, 40/90/160 cavalry), not Cossacks II.

## Sources
- https://cossacks2modding.wiki.gg/wiki/Modding_Basics_Guide (CC BY-SA 4.0)
- http://cossacksworld.ucoz.co.uk/forum/29-285-1
- http://cossacksworld.ucoz.co.uk/index/engine_settings/0-213
- http://cossacksworld.ucoz.co.uk/index/villages/0-227
- http://cossacksworld.ucoz.co.uk/index/md_file_info_2/0-232
- https://swordandarrow.ucoz.com/index/md_files/0-19
- https://ouaz.github.io/cossacks2-units/index2.htm
