---
name: habsburg-rts-dev
description: Development rules for an original 2D sprite-based 19th century real-time strategy game inspired by Cossacks II, with line infantry, morale, and a Habsburg/Hungarian campaign. Use this skill for any work on the game, including code, sprites, unit data, maps, missions, AI, performance and design decisions, even if the user only says "the game".
---

# Habsburg RTS development

## The game
An original real-time strategy game about massed 19th century armies, drawn with 2D sprites on a top-down, angled view.

Design pillars, in priority order:
1. **Formations matter.** The player commands regiments, not single soldiers.
2. **Volleys are a decision.** Fire early and weakly, or hold and risk the charge.
3. **Morale breaks units** before casualties destroy them.
4. **Runs on modest hardware.**

If a feature serves none of these, question it before building it.

## Originality
- Use Cossacks II as design inspiration only.
- Never copy its code, sprites, sounds, maps, text or name.
- Record the source and license of every third-party asset in `CREDITS.md`.

## Stack (proposed default)
Godot, latest stable 4.x, with typed GDScript. Optimize in C# or GDExtension only after profiling shows a need.

```
game/
  sim/        # rules only: no nodes, no rendering
  view/       # sprites, camera, effects
  ui/
  data/       # units, maps, missions as .tres or .json
  assets/     # sprite sheets, audio
  tests/
CREDITS.md
```

## Game mechanics
Read `GAME_MECHANICS.md` before changing combat, morale, movement or economy. Update it in the same change.
Numbers reuse `docs/C2_MODDING_REFERENCE.md` where the original publishes them (ranges, reload, village guards, morale build-up) — don't invent parallel values. Values marked **(reading)** there are untested starting values.

## Architecture rules
- `sim/` never reads from `view/`. The view reads simulation state and draws it.
- Step the simulation at a fixed 20 ticks per second.
- Use one seeded `RandomNumberGenerator`, so battles can be replayed.
- Unit stats live in `data/`, never hard-coded in logic.
- A regiment is the unit of logic. Soldiers are visual slots inside it.

### Example: volley fire
```gdscript
func fire_volley(target: Regiment, distance: float, rng: RandomNumberGenerator) -> void:
    if reload_left > 0.0 or distance > stats.max_range:
        return
    var accuracy := 0.5 * (1.0 - distance / stats.max_range)
    var hits := int(soldiers * accuracy * rng.randf_range(0.7, 1.3))
    hits = mini(hits, target.soldiers)
    target.soldiers -= hits
    target.morale -= hits * 1.5
    reload_left = stats.reload_seconds
```

## Sprites
- 8 facing directions, ordered E, SE, S, SW, W, NW, N, NE (one row each).
- One frame per column. Start with idle, march, fire, reload, death.
- Same cell size and foot anchor on every infantry sheet (start at 48×64 px).
- Placeholder art is fine until the combat is fun.

```gdscript
static func direction_row(facing: Vector2) -> int:
    return posmod(roundi(facing.angle() / (TAU / 8.0)), 8)
```

## Rendering many soldiers
- Never make one node per soldier.
- Use one `MultiMeshInstance2D` per sprite sheet, with `use_custom_data` enabled.
- Instances draw in buffer order, so write them sorted by screen Y. Soldiers on different sheets will not sort against each other; combine sheets into one atlas when that shows.

```glsl
shader_type canvas_item;
uniform vec2 sheet = vec2(8.0, 8.0); // frames, directions

void vertex() {
    vec2 uv = vec2(UV.x, 1.0 - UV.y); // QuadMesh is flipped in 2D
    UV = (uv + INSTANCE_CUSTOM.xy) / sheet; // xy = frame, row
}
```

**Performance target (proposed):** 5,000 soldiers at 60 fps on integrated graphics. Test this early.

## Movement
- Find paths per regiment, not per soldier.
- Soldiers steer toward their formation slot.
- Test narrow bridges, village streets and wheeling formations.

## Campaign content (proposed)
Hungarian War of Independence, 1848–49.

| Mission | Date | Teaches |
|---|---|---|
| Pákozd | 29 Sep 1848 | Line, march, volley |
| Isaszeg | 6 Apr 1849 | Morale, woods, reserves |
| Buda | May 1849 | Siege and artillery |
| Temesvár | 9 Aug 1849 | Combined arms |

Check dates, commanders, uniforms and orders of battle against sources before putting them in the game. Note where a mission departs from history.

## Milestones
1. Two regiments march, shoot and rout. **Done when** holding fire changes who wins.
2. 5,000 animated sprites. **Done when** the performance target is measured.
3. Cavalry, artillery, terrain.
4. Simple enemy AI that keeps a reserve and retreats.
5. One complete mission with win and loss conditions.
6. Remaining missions. Multiplayer is out of scope for now.

## How to work on this project
- The developer learns by doing: show a runnable example first, then explain briefly.
- Make one small, testable change at a time and say how to try it.
- Add a test for every `sim/` rule.
- Profile before optimizing.
- Ask before adding a dependency or changing the architecture rules.

## Open decisions
- Which side the player leads: Habsburg, Hungarian or both.
- Game title and final art direction.

## Decided
- 2026-12-30: keep the economy and village capture — the base game is a strategy game (villages, powder, recruits, victory conditions), not battles only. Milestone plan: `docs/PROGRESS.md`.
