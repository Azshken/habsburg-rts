# Game mechanics

**[C2]** = how Cossacks II does it, taken from reviews, forum posts and fan pages (not verified in-game).
**[Ours]** = proposed design for this game. All numbers are untested starting values.

## Core loop
Take villages → raise regiments → move them in good order → win the firefight → hold what you took.

## Regiments
- **[C2]** Infantry squads are 120 men, cavalry 45, specialists 15. An officer, drummer and standard bearer raise morale.
- **[Ours]** Same sizes. Start with line infantry only. The three command figures give morale bonuses and can be lost.

## Formations
| Formation | Good for | Weakness | Source |
|---|---|---|---|
| Line | Firepower | Flanks and rear | [C2] |
| Column | Fast marching | Little fire | [C2] |
| Square | Stopping cavalry | Cannot move | [C2] |

- **[C2]** Lines can fire by ranks, one rank shooting while another reloads.
- **[Ours]** Changing formation takes 4 s. A regiment caught changing gets no formation bonus.

## Shooting
- **[C2]** Damage falls with distance, reloading is slow, and shots consume coal. Without it, troops cannot reload.
- **[Ours]** Range 200 m, reload 15 s.
- **[Ours]** A marching regiment cannot fire. It must halt at its destination before a volley.

```text
hits        = soldiers × 0.5 × (1 − distance / range) × random(0.7 to 1.3)
morale loss = hits × 1.5   (× 1.5 again from flank or rear)
```

Worked example: 120 men, target morale 100, average roll.

| Volley | Hits | Target morale after |
|---|---|---|
| 150 m, front | 15 | 77.5 |
| 50 m, front | 45 | 32.5 |
| 50 m, flank | 45 | routs |

## Morale
- **[C2]** Being shot at, flank and rear attacks, and cavalry charges wear morale down. A broken squad flees and cannot be controlled.
- **[Ours]** Maximum 100. At 30 or below the regiment routs. It can be rallied once it is out of enemy range for 20 s, returning with 50.
- Rallying is our change: it keeps one bad volley from removing a regiment for good.

## Fatigue
- **[C2]** Marching off road tires troops, marching on road does not. Exhaustion starts draining morale.
- **[Ours]** Fatigue 0–100. Off road +2 per second, resting −5 per second. At 100, morale drops 1 per second.

## Stand ground
- **[C2]** Troops left standing in position gain a defense bonus.
- **[Ours]** A line or square idle for 5 s takes 25% less morale loss.

## Melee and cavalry
- **[C2]** Cavalry tires quickly at the gallop. Heavy cavalry charges hit morale hard.
- **[Ours]** A charge into a flank, rear or reloading line costs the target 40 morale. A charge into a formed square fails.

## Artillery
- **[Ours]** Long range, slow to move, strongest against columns and squares, helpless in melee. Guns can be captured.

## Villages and economy
- **[C2]** Peasants gather wood and stone. Villages produce coal, iron, gold or food, and are taken by defeating their militia. Supplies travel to town on pack horses.
- **[Ours, first version]** Villages give two things: supplies (recruiting) and powder (shooting). Capture by clearing the militia and holding the center for 10 s. No peasants or buildings yet.

## Winning
- **[C2]** In skirmish, you win by taking all villages or destroying the enemy's town centers.
- **[Ours]** Skirmish: hold most villages for 5 minutes, or rout the enemy army. Campaign missions set their own goals.

## Build order
1. Line, volley, morale, rout, select and march — **implemented** (prototype in `game/`: left-click selects, right-click marches, two regiments start 160 m apart, player fires with Space, enemy fires automatically, rout ends the battle)
2. Column, square, rally
3. Fatigue and roads
4. Cavalry, then artillery
5. Villages and powder

## Open questions
- Is a full economy with peasants and buildings wanted later?
- Should the player choose when to fire, or set a fire-at-range order per regiment?

## Sources
- https://en.wikipedia.org/wiki/Cossacks_II:_Napoleonic_Wars
- https://www.gamespot.com/articles/cossacks-ii-napoleonic-wars-hands-on/1100-6118262/
- https://www.mobygames.com/game/18267/cossacks-ii-napoleonic-wars/reviews/windows/
- https://forums.totalwar.org/vb/archive/index.php/t-48074.html
- https://ouaz.github.io/cossacks2-units/index2.htm
- https://en.namu.wiki/w/%EC%BD%94%EC%82%AD%202:%20%EB%82%98%ED%8F%B4%EB%A0%88%EC%98%B9%20%EC%A0%84%EC%9F%81
