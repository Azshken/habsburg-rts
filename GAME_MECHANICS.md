# Game mechanics

**[C2]** = how Cossacks II does it, taken from reviews, forum posts and fan pages (not verified in-game).
**[Ours]** = proposed design for this game. All numbers are untested starting values.

## Core loop
Take villages → raise regiments → move them in good order → win the firefight → hold what you took.

## Controls
- **[Ours]** WASD works alongside right-click march: W/S step forward and back, A/D sidestep, all relative to facing. Forward steps and sidesteps use the march speed (3 m/s, `march_speed_mps`); backward steps (S) are slower at 1.0 m/s (`backward_speed_mps`), task 007. Diagonal input normalizes so it is never faster.
- **[Ours]** March speed is 3 m/s (`march_speed_mps` in `game/data/`). Playtest round 1 (task 005): 1.5 m/s took minutes to reach the enemy; 3 m/s — the top of historical double-quick pace — closes the two regiments from their 160 m start to charge range (~10 m; melee is not implemented yet, so no contact constant exists in sim/) in ~25 s when both close, ~50 s when only one marches.
- **[Ours]** Q/E hold: rotate smoothly at the data/ turn rate (10°/s — playtest 2: 30°/s is still too fast; a regiment cannot turn faster than that).
- **[Ours]** Shift+Q/E: aim small turn steps of 22.5° (180°/8). Each press of Q or E while Shift is held adds or deducts 22.5° from the aimed target; the rectangle marker accumulates and shows the target facing. Sign convention: Q subtracts (counterclockwise), E adds (clockwise) in the y-down 2D frame. The action executes only when Shift is released, and the regiment then rotates toward the marker at the turn rate. No tap-vs-hold timing: plain Q/E is always a smooth hold.
- **[Ours]** Right-click hold: a destination rectangle appears at the cursor with the formation's placement; turn the mouse to aim; releasing the mouse button executes the march.
- **[Ours]** R tap: about-face — a 180° turn done as a unique animation where the soldiers turn in place where they stand, after a slight delay (about 1 s, `about_face_delay_s` in data/). Issuing it halts the regiment (cancels the march, held keyboard control, pending aims and executing turns); the regiment cannot fire during the wind-up, and X cancels it.
- **[Ours]** Backspace: restart (moved off R, which is now the about-face).
- **[Ours]** X stops the regiment: cancels any march order and any held keyboard movement or turn.
- **[Ours]** V: recruit — reinforces the blue regiment at the nearest owned village within its capture radius (task 011; see "Villages and economy"). R is taken by the about-face, so recruiting got the next free key.
- **[Ours]** Conflict rule (chosen): a new keyboard movement or turn cancels an active march; a new march order cancels held keyboard control. Because right-click is hold-to-aim, the march *issues* when the button is released — holding the mouse (or Shift) to aim cancels nothing until release executes it. A key already held does not re-cancel a fresh march until it is released and pressed again. While key-moving or turning, the regiment cannot fire (same as marching).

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
- **[Ours]** Keys 1/2/3 select line, column or square. Changing formation takes 4 s (`formation_change_s`); a regiment caught changing gets no formation bonus. Column marches at `column_march_speed_multiplier` (1.5×) the normal march speed. Square ignores march orders and halts held movement.
- **[Ours]** Formation changes are visible (task 008): each soldier runs from its current position to its new slot at `re_form_speed_mps` — no teleporting; the re-form runs until the last soldier arrives, even past the 4 s window. Idle soldiers stand on their slots, and slots follow the regiment's facing while marching and turning. Line is wide/shallow, column narrow/deep, square a hollow block (slot dimensions in `data/`). The square packs at `square_slot_spacing_m` into a compact block, and every layout adapts to the regiment's current soldier count — casualties re-form the survivors into the adapted layout (closing ranks).

## Shooting
- **[C2]** Damage falls with distance, reloading is slow, and shots consume coal. Without it, troops cannot reload.
- **[Ours]** Range 200 m, reload 15 s.
- **[Ours]** A marching regiment cannot fire. It must halt at its destination before a volley.
- **[Ours, task 010]** Every volley that fires spends 5 powder (`powder_per_volley`, after the C2 fusilier's 5 coal per shot) from the shooter's side stockpile. A side with less than the cost cannot fire: no hits, no reload. Applies to player and enemy alike.

```text
hits        = soldiers × 0.5 × (1 − distance / range) × random(0.7 to 1.3)
morale loss = hits × 1.25   (× 1.5 again from flank or rear)
```

Worked example: 120 men, fresh regiment (morale 95: 65 base + 3 command figures), average roll.

| Volley | Hits | Target morale after |
|---|---|---|
| 150 m, front | 15 | 76.25 |
| 50 m, front | 45 | 38.75 |
| 50 m, flank | 45 | routs (10.63 ≤ 30) |

## Morale
- **[C2]** Being shot at, flank and rear attacks, and cavalry charges wear morale down. A broken squad flees and cannot be controlled.
- **[Ours]** One morale bar per regiment. Maximum = base morale: 65, plus 10 each for a living officer, drummer and flag bearer, plus 1 per 5 kills. Command figures start alive and are counted on the regiment; losing one lowers the max. The bonuses count toward the max.
- **[Ours]** Loss is 1.25 per hit, ×1.5 from flank or rear — judged by geometry: an attack landing more than 60° off the target's facing (frontal cone ±60°, from `game/data/`) counts as flank or rear.
- **[Ours]** Passive regen: 0.25/s (`morale_regen_per_s`) up to the current maximum, never above — but only outside combat. Combat starts when the regiment fires or is fired at, and ends 60 s after the last such event (`combat_end_s`); no passive regen while in combat or panicked.
- **[Ours]** Firing wins morale back: +0.5 per hit landed (`fire_hit_morale`), capped at the current maximum.
- **[Ours]** Rout at 30 or below. A routed regiment panics (task 007): no control, no firing; it flees away from the enemy at 10 m/s (`panic_speed_mps`) until it is out of the enemy's shooting range (200 m) or 20 s (`panic_s`) has elapsed, whichever comes first. Then it halts, the player regains control, and morale is set to 40 (`panic_recover_morale`) so it does not instantly re-rout.
- Panic replaces rallying (task 007): a rout must feel like real lost progress — the regiment loses ground and momentum, but one bad volley still does not remove it for good. A rout alone does not end the battle: the battle ends when a regiment is destroyed, or when both regiments rout at once (a draw).

## Fatigue
- **[C2]** Marching off road tires troops, marching on road does not. Exhaustion starts draining morale.
- **[Ours]** Fatigue 0–100. Off road +2 per second, resting −5 per second. Fatigue is separate from morale: when it runs out, further marching drains morale, but morale never drops below 31 from fatigue — fatigue alone cannot rout.

## Stand ground
- **[C2]** Troops left standing in position gain a defense bonus.
- **[Ours]** Replaces "fortification". It starts after 60 s idle in line (`stand_ground_line_idle_s`) and 5 s idle in square (`stand_ground_square_idle_s`); moving or issuing an order resets it. For now it gives 25% less morale loss (`stand_ground_morale_reduction`). Defense and melee bonuses come with the melee task.

## Melee and cavalry
- **[C2]** Cavalry tires quickly at the gallop. Heavy cavalry charges hit morale hard.
- **[Ours]** A charge into a flank, rear or reloading line costs the target 40 morale. A charge into a formed square fails.

## Artillery
- **[Ours]** Long range, slow to move, strongest against columns and squares, helpless in melee. Guns can be captured.

## Villages and economy
- **[C2]** Peasants gather wood and stone. Villages produce coal, iron, gold or food, and are taken by defeating their militia. Supplies travel to town on pack horses.
- **[Ours, first version]** Villages give two things: supplies (recruiting) and powder (shooting). Capture by clearing the militia and holding the center for 10 s. No peasants or buildings yet.
- **[Ours, task 009]** The first version is implemented. A scenario starts with 3 villages, all neutral, spread between the armies (`game/sim/village.gd`, `game/main.gd`). Each keeps a militia garrison: a `Regiment` with its own stats in `game/data/militia.tres` — 30 soldiers, shorter range (150 m) and lower morale (55) than line infantry, no command figures. The militia fires automatically at the nearer regiment in range, like red does, and panics and recovers like any regiment (task 007).
- **[Ours, task 009]** Capture: the militia must be cleared (destroyed or routed) AND one side's regiment inside the capture radius (~20 m, `game/data/capture_rules.tres`) for the hold time (10 s). The timer counts down while the same side holds; it pauses when the holder leaves the radius and resumes on return; a different side entering resets it to a full hold for that side; both sides inside is contested and nobody holds; a militia that recovers from rout resets the timer. Holding a village you already own does nothing. The garrison does not respawn when the village changes owner (recruits come in task 011).
- **[Ours, task 010]** Powder and supplies (implemented): each side holds stockpiles of both in the sim (`game/sim/battle.gd`), starting at 100 powder and 50 supplies each (untested starting values, `game/data/economy.tres`). Every village a side owns produces 0.5 powder/s and 1 supply/s for that side (`powder_per_village_per_s`, `supplies_per_village_per_s`); neutral villages produce nothing. Firing spends powder (see Shooting); supplies only accumulate — spending them on recruits is task 011. No stockpile cap yet (follow-up), and militia volleys do not spend powder yet (follow-up).
- **[Ours, task 011]** Recruits (implemented): supplies are spent at held villages. A regiment that is not routed and stands within the capture radius (~20 m, the same radius as capture) of a village **it owns** reinforces there: each soldier added costs `recruit_cost_per_soldier` (25 supplies — C2 reference: the Austrian fusilier's PRICE is 20 food + 5 iron per man), and the regiment never grows past `recruit_max_soldiers` (120 = one full squad) — casualties can be replaced, the cap never exceeded. Partial reinforcement is allowed: spend what the stockpile allows, up to the cap, and charge per soldier actually added (`recruit`/`player_recruit` in `game/sim/battle.gd`, values in `game/data/economy.tres`). Key V (HUD shows the stockpile from 010 plus a hint with the number of men V would add now) recruits the blue regiment at the nearest owned village in radius. Raising brand-new regiments is out of scope (needs a spawn-point concept — later task); red's AI does not recruit yet (task 013 may).

## Winning
- **[C2]** In skirmish, you win by taking all villages or destroying the enemy's town centers.
- **[Ours]** Skirmish: hold most villages for 5 minutes, or rout the enemy army. Campaign missions set their own goals.

## Build order
1. Line, volley, morale, rout, panic, select and march — **implemented** (prototype in `game/`: left-click selects, right-click marches, two regiments start 160 m apart, player fires with Space, enemy fires automatically; morale, rout and panic live in sim/ — a rout alone no longer ends the battle; a panicked regiment flees until out of the enemy's range or 20 s)
2. Column, square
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
