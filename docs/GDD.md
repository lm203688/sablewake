# Sablewake: Ember Horde — Game Design Document

Version 1.0 · Godot 4.8 · iPhone / iPad (portrait) · Premium offline · English only

## 1. Concept

**Elevator pitch.** Sablewake has gone dark. You are its last Lamplighter. Drag with one thumb through a hand-drawn gothic horde for eight minutes, let your relics strike on their own, ride Cinder chain explosions, Awaken relics with linked rites, and break the Unlit King at the final bell.

**Genre.** Survivor-like / bullet-heaven roguelite (auto-attacking, level-up card picks, 8-minute runs, meta-progression).

**Design pillars.**

1. **One thumb, no friction.** Movement is the only manual action; aiming is automatic. A run starts in two taps (BEGIN VIGIL → SET OUT) after a four-page optional tutorial.
2. **Chains feel like fireworks.** Cinder spreads on death and detonates packs; the visual reward for clustering enemies is the core spectacle.
3. **Build chase in eight minutes.** Six relics + six rites; Lv5 relic + Lv3 linked rite unlocks an Awakened gold card with a new attack pattern.
4. **Every fall feeds the next vigil.** Soot buys six permanent rites; Daily Watch and per-character bests give reasons to return; no account, no network.
5. **Premium, private, complete.** One price, no ads/IAP/analytics/tracking; 100% offline; all art and audio generated in-engine.

**Tone & references.** Gothic midnight: rose-window stained glass, candlelit pillars, soot and ember gold on deep indigo. Influences: one-thumb survivor structure, but with a warm chandelier-gothic palette rather than pixel/cyber styling (Neon Breach, the previous title, is a cyberpunk deckbuilder — deliberately different genre and look).

## 2. Core loop

```
Title → Prepare (Lamplighter + Threat) → [first run: How to Play] → 8:00 Watch
   ↳ move (drag) → auto-attack relics → pick up XP gems / hearts / caches
   ↳ level-up: pick 1 of 3 (relic new/up, rite new/up, Awaken card)
   ↳ bosses at 1:30, 3:20, 5:10, 7:10 → defeat Unlit King → survive to 8:00 → Victory
   ↳ death → Defeat result → soot added to Sanctum → repeat / Daily / Compendium
```

**Controls.**
- Touch/mouse drag: 38 world-pixel dead-zone; Lamplighter accelerates toward pointer relative to press anchor and moves at `move_speed`. Full-speed drag radius 38 px.
- Wick Burst: tap the bottom-right ember seal (world center 318,564; hit radius 34); consumes one charge, deals ring damage and grants a short ward.
- Pause: top-right button (world 328,6 24×24, hit grow 6) or Esc.
- Menus: tap; keyboard Enter confirms on help, Esc closes/pauses.
- Touch emulation from mouse is enabled for desktop testing.

**Run structure.**
- Duration 8:00 (`RUN_DURATION = 480`). Playfield is 348×556 rounded arena inside the 360×640 logical canvas.
- Acts (visual palettes): I 0:00–3:20 (rose window blues), II 3:20–5:30 (candle amber), III 5:30–8:00 (ash violet).
- Bosses: **The Hollow Choir** (1:30, 620 HP, summon + ring), **Bone Vicar** (3:20, 1120 HP, dash + fan), **The Wax Matriarch** (5:10, 1980 HP, summon + puddles + ring), **The Unlit King** (7:10, 3600 HP, ring + dash + summon + fan; scaled by act/threat).
- Victory = Unlit King dead and the timer reaches 8:00. If the King is alive at 8:00, the night overwhelms the player (defeat). Bosses scale with threat and act multipliers.
- Abandon from pause ends the run as defeat with reason "You left the watch." and still banks collected soot.
- Spawns use an act-scaled weighted table (`SPAWN_TABLE`): Mote/Husk from 0:00, Wretch 0:28, Splitter 0:42, Bloat 1:02, Bell Spitter 1:18, Grave Knight 2:00, Cinder Dasher 2:18, Lamp Eater 2:56, Gargoyle 3:30. Cap 190 enemies.

## 3. Systems

### 3.1 Relics (weapons) — 10 archetypes × 5 levels + Awakening

Every relic has base damage/cooldown that scale per level (`+dmg_l`, `-cd_l`), a `kind` used by the renderer/projectile logic, and one linked rite at level 3+ that unlocks its Awakened form (relic Lv5 + rite Lv3+ → the next level-up offers a gold Awaken card; taking it replaces the base relic with `evolved=true` and its new pattern).

| Relic | Kind | Base role | Linked rite | Awakened form |
|---|---|---|---|---|
| Cinder Bolt | bolt | Seeking ember at nearest shade; applies Cinder | Bellows | Sunlance — piercing solar lance + burn |
| Halo Blades | orbit | Orbiting blades around the Lamplighter | Wax Seal | Eclipse Crown — wide eclipsed sun ring |
| Censer Swing | nova | Sweeping censer burst around player | Wide Veil | Dawn Censer — larger golden nova + chain |
| Moth Swarm | homing | Homing moths that tag and bite | Pinion Charm | Seraph Swarm — more, faster seraphs |
| Chain Spark | chain | Lightning that arcs between enemies | Storm Coil | Tempest Choir — multi-arc storm |
| Thorn Hymn | aura | Damage aura and thorns around player | Iron Rosary | Requiem Field — wide deadly aura |
| Candle Fan | cone | Forward fan of candle flames | Moon Dial | Pyre Choir — rotating pyre fans |
| Glass Rain | zone | Glass shards falling in target zones | Glass Rosary | Winter Peal — frost zones that slow |
| Belladonna | boomerang | Poisoned belladonna thrown and returning | Reliquary | Moon Reaper — reaping boomerangs |
| Grave Sigil | sigil | Marked sigil zones that erupt | Tallow Heart | Sunburst Sigil — chained sunburst eruptions |

Cinder mechanic: many hits apply `cinder` stacks; when a marked enemy dies, `cinder_boom` deals area damage equal to a share of the killing relic/player damage, refreshes/chains Cinder to nearby survivors with falloff and a per-frame chain budget. Evolutions and cinder-scaling picks lean into this loop.

### 3.2 Rites (passives) — 10 × 5 levels

| Rite | Effect per level | Paired relic |
|---|---|---|
| Bellows | +8% damage | Cinder Bolt |
| Wax Seal | +9% area | Halo Blades |
| Wide Veil | +6% move speed | Censer Swing |
| Pinion Charm | +8% projectile speed; +1 projectile at Lv5 | Moth Swarm |
| Storm Coil | −6% weapon cooldown | Chain Spark |
| Iron Rosary | +1 armour every 2 levels, +5 max HP | Thorn Hymn |
| Glass Rosary | +20% pickup radius, +5% XP | Glass Rain |
| Moon Dial | +10% duration, +4% area | Candle Fan |
| Tallow Heart | +18 max HP, +0.2 HP regen | Grave Sigil |
| Reliquary | +6% crit chance, +8% soot | Belladonna |

Limits: 6 relics, 6 rites; level cap 60. Level-up offers 3 weighted choices from legal pools (new relic/rite, rank-ups, Awaken card when eligible); each pick restores 5% HP. A level-up occurring during a run pauses simulation until chosen; multiple queued levels are resolved in sequence.

### 3.3 Player stats and survival

- Base 100 HP; invulnerability window after a hit; hit flash; armour reduces incoming damage; damage-taken events feed Blaze cooldown.
- **Blaze heat:** kills raise heat; damage raises it further; taking a hit cools it. Higher Blaze multiplies damage (up to a cap) and is shown as the HEAT bar near HP. Reaching the top shows the BLAZE badge.
- **Wick Burst:** max charges (1 base, +1 for The Unlit, +1 from meta grace? per design: `burst_max`, grace improves recharge rate); charge progress 0–100 shown as a ring around the ember seal and as pips; using it fires a wide nova, knocks back/scorches nearby enemies, grants brief invulnerability (`invuln`), and resets recharge.
- Pickups: XP gems (attracted by pickup radius), hearts (heal 18% max HP), and chests dropped by elites/bosses (8 soot plus one immediate random legal build upgrade — never an Awaken card).
- Enemy behaviours: chase, zigzag, ranged shots (`enemy_shots`), dash with telegraph, orbit_ranged; elites get a gold ring/crown and extra stats; zone hazards and sigil warnings telegraph boss attacks before detonation.

### 3.4 Lamplighters

| ID | Name / Title | Stats | Starter | Unlock |
|---|---|---|---|---|
| wren | Wren, The Lamplighter | +10% area | Cinder Bolt | Default |
| mara | Mara, The Ashwright | +18% damage, −10% max HP | Censer Swing | Survive 3:00 in any vigil |
| tobias | Tobias, The Bellringer | −14% cooldowns, +15% projectile speed, −10% HP | Chain Spark | Awaken any relic once |
| ione | Sister Ione, The Reliquary | +2 armour, +25% pickup radius and XP, −8% move speed | Thorn Hymn | Survive 6:00 in any vigil |
| unlit | The Unlit, Crownless | +25% Cinder chain radius, +1 burst charge, −10% HP | Grave Sigil | Defeat The Unlit King |

### 3.5 Threat levels

| Threat | Enemy HP | Enemy damage | Soot | Spawn rate |
|---|---|---|---|---|
| Cinder | ×1.00 | ×1.00 | ×1.00 | ×1.00 |
| Flame | ×1.35 | ×1.12 | ×1.50 | ×1.18 |
| Eclipse | ×1.80 | ×1.25 | ×2.00 | ×1.32 |

All three Threat levels are selectable from the Prepare screen once at least Cinder is available; the `THREATS` table lists all three.

### 3.6 Enemies (10) and bosses (4)

| Enemy | HP | Speed | Damage | XP | Behaviour / note |
|---|---|---|---|---|---|
| Mote | 11 | 64 | 4 | 1 | zigzag swarm filler |
| Husk | 26 | 41 | 7 | 2 | steady chaser |
| Wretch | 17 | 80 | 5 | 2 | fast zigzag |
| Splitter | 49 | 36 | 7 | 4 | splits into 2 on death |
| Bloat | 82 | 28 | 11 | 6 | slow tank |
| Bell Spitter | 31 | 34 | 6 | 4 | ranged shot (7 dmg, 2.3s) |
| Grave Knight | 58 | 38 | 9 | 5 | 2 armour |
| Cinder Dasher | 38 | 52 | 10 | 4 | telegraphed dash (2.6s) |
| Lamp Eater | 72 | 46 | 9 | 6 | orbits and fires (6 dmg, 3.0s) |
| Gargoyle | 120 | 42 | 12 | 10 | ranged (8 dmg, 2.8s) |

Bosses as in §2; each has distinct in-engine geometry (choir mask, bone mitre, wax crown, towering king) and telegraphed patterns: summon adds, expanding rings with safe gaps, bone fans, dash lanes, wax puddles.

### 3.7 Sanctum (meta progression)

Six permanent tracks × 5 levels; costs per next level `[25, 55, 95, 150, 220]` soot:

| Track | Name | Per rite | Palette |
|---|---|---|---|
| kindling | Kindling | +4% damage | ember |
| pace | Pilgrim Pace | +3% move speed | teal |
| vitality | Deep Lungs | +10 max HP | rose |
| greed | Gleaning | +6% XP | ice blue |
| grace | Last Rites | +1 armour every 2 rites, +6% burst recharge | gold |
| fortune | Sootfall | +8% soot earned | violet |

Soot earned per run = sum of pickups/kills/bosses scaled by threat and fortune, plus a score-based bonus shown at result (`+N SOOT`, total soot).

### 3.8 Daily Watch

- Uses local date string (`YYYY-MM-DD` in device local time); seed = `int(date digits) * 97 + 13`, fixed Wren + Cinder, no meta upgrades applied, so every player on the same local date gets the same run.
- One scored attempt per day updates streak and daily best; additional attempts are allowed for practice but do not extend streak (per `SableSave.record_run` and `daily_status`). Yesterday is computed with Unix time −86400 for streak continuity.
- Title shows Daily Watch with STREAK pill; Daily screen shows today state, streak, best, best date, and start button.

### 3.9 Compendium, achievements, tips

- Compendium tabs: **Relics** (10 base relics with Awakened forms and pairings), **Rites** (the 10 passive rites), **Shades** (14 entries: 10 enemies + 4 bosses with lore blurbs and stat hints).
- Achievements stored as four booleans: survive 3:00, survive 6:00, Awaken a relic once, and defeat the Unlit King (victory). Newly earned achievements and newly unlocked Lamplighters appear on the result panel under "THE WATCH REMEMBERS" (e.g., "The Unlit King falls — The Unlit unlocks.").
- Save file `user://sablewake_save.json` (versioned), written after runs, purchases and settings; reset progress clears progress but keeps settings.

### 3.10 Settings & help

- Toggles: Music, Sound Effects, Screen Shake, Damage Numbers; Privacy blurb ("premium offline; no ads/IAP/account/tracking; progress stored on device"); Reset progress with in-app confirmation modal.
- How to Play: 4 pages (Hold the Night / Cinder Chains / Awaken Relics / The Wick & the Blaze), each with body copy and an illustrated cheat-sheet panel; first launch jumps here automatically before the first run; Skip or last-page finish calls `mark_help_seen()`.

## 4. UX / Screen map and art direction

Screens (all custom-drawn with `_draw` in `menu_view.gd`, `field_view.gd`, `hud_view.gd`):
Title → Prepare → Daily / Sanctum / Compendium (3 tabs) / Settings / Help → Play overlays (Level-up 3 cards, Pause, Result).

**Visual language.** Deep indigo `#0a0c14` / `#111522`, ivory `#f6ead0`, ember `#ff8a3d`, gold `#ffc857`, rose `#ff6f87`, verdigris `#58d6c2`, violet `#a78bfa`. Title has a rose window, lantern emblem with moth wings, serif-like spaced wordmark. Combat uses custom vector sprites: 10 enemy shapes with distinct silhouettes (motes, husks, splitter blobs, knights, spitters, dashers, eaters with eyes, gargoyles), elite gold ring/crown, boss-specific silhouettes and health bar. Effects: cinder explosions (orange rings), chain lightning polylines, frost zones (teal), damage numbers, death puffs, sigil warnings, level-up burst, awaken rays, ending fade. HUD: timer, LV pill, XP bar, kill count, soot count, HP bar, HEAT bar + BLAZE badge, act/next boss line, boss name + segmented HP bar, Wick Burst seal with recharge ring, relic glyph row with gold rings for Awakened, passive pips, 16s touch hint, banner toasts. Safe contrast: ivory text on dark indigo; enemy shapes are shape-coded beyond colour.

**Audio.** Fully procedural (`audio.gd`): 22 synthesized SFX (click/select/deny/buy/shoot/moth/chain/hit/kill/hurt/pickup/cinder/boom/burst/levelup/awaken/boss/boss_down/victory/defeat/chest/heal) and two 8-second looping music beds (menu/run; end reuses menu), 16 kHz SFX / 12 kHz music in 16-bit mono `AudioStreamWAV`, 7 pooled SFX players + 1 music player. Settings toggle music/SFX; capture mode disables audio; headless skips synthesis. Played live on device, no audio files shipped.

**Scene/state machine.** `main.gd` owns `screen` (`title/prepare/daily/sanctum/compendium/settings/help/play/pause/levelup/result`), `in_world` visibility (`FieldView`, `HudView` visible only in world; HUD hidden under Level-up), fixed-step simulation for `play` (1/60 step, max 5 steps/frame), pause/level-up freeze, screen shake decay, banner and toast timers, pointer/touch/keyboard input, menu tap dispatch via `MenuView.build_buttons()` rects shared with drawing.

## 5. Technical architecture

| File | Responsibility |
|---|---|
| `scripts/data.gd` (`SableData`) | All content tables, balance constants, palette, helpers (formatting, catalog lookups, threat index) |
| `scripts/engine.gd` (`GameEngine`) | Pure simulation: player, weapons/passives, enemies, bosses, projectiles, enemy shots, zones, sigils, gems, pickups, effects, events, damage/cinder/chains, leveling, scoring, summary/build snapshot, `simulate()` for tests/captures, debug hooks |
| `scripts/save.gd` (`SableSave`) | JSON persistence, defaults/migration, meta purchases, unlocks, achievements, daily state, settings, compendium, `record_run()` |
| `scripts/main.gd` | App controller, state machine, save integration, daily date/seed, input, event→audio/banner/shake mapping, tutorial gating |
| `scripts/field_view.gd` (`FieldView`) | World rendering (`_draw`), world↔screen transform, camera shake |
| `scripts/hud_view.gd` (`HudView`) | World-space HUD rendering and hit geometry for pause/burst |
| `scripts/menu_view.gd` (`MenuView`) | All menu screens, overlays, modals, button rect provider, help illustrations, result counsel block |
| `scripts/ui_kit.gd` (`UIKit`) | Fonts, colours, text/paragraph wrap, panels/buttons, glyphs, lantern emblem, character portraits, flame/star/glow helpers |
| `scripts/audio.gd` (`SableAudio`) | Procedural WAV synthesis and pooled playback |
| `scripts/capture_shots.gd` | Deterministic 14-pose screenshot driver with fixture save |
| `scripts/render_icon.gd` | Renders 1024×1024 RGB App icon via SubViewport |
| `tests/test_rules.gd` | 303 deterministic checks over data integrity, combat math, evolutions, cinder, bosses, daily, save/meta, completion paths |
| `tests/smoke_ui.gd` | Drives every screen, run start, simulation, level-up, pause, abandon, result, return |

**Godot settings.** GL Compatibility renderer, base viewport 360×640, `stretch/mode=canvas_items`, `stretch/aspect=expand`, portrait orientation, `emulate_touch_from_mouse=true`, ETC2/ASTC VRAM compression, desktop window override 720×1280 for preview, boot splash dark indigo. No external plugins; Lato (OFL) bundled; icon rendered from the in-game emblem.

**Determinism.** Runs seeded by RNG seed (timestamp-derived in play, `debug_seed` in captures/tests; Daily seed from date). Engine uses its own `RandomNumberGenerator`; `simulate(seconds, move, auto_pick)` advances fixed steps and picks upgrades automatically, enabling CI balance probes and reproducible screenshot poses.

**Test/verification snapshot (build 1.0, pre-submission).**
- `tests/test_rules.gd`: `RULES PASS: 303 checks, 0 failures`.
- `tests/smoke_ui.gd` (xvfb 360×640, audio enabled): title → prepare (10 buttons) → daily (2) → sanctum (7) → compendium (4) → settings (6) → help (4) → run (t≈0.05) → simulate 42s (enemies≈6, HP 100) → level-up 3 choices → pick → play → pause → abandon → result (19 summary keys) → title; 0 script errors (only ALSA fallback noise in xvfb).
- Capture: `CAPTURE DONE 14 shots` at 720×1280; boss pose seed 7001 Wren/Flame at 431.8s `The Unlit King hp=4668 alive=true`; victory pose seed 7006 Wren/Cinder with fixture meta at 434.6s `fin=true vic=true` (score ≈34,159, 4,798 kills, LV56, 4 bosses, 5 Awakened). Note: seed 7001 with the same fixture meta dies at 313.9s — evidence of seed variance worth watching in live data.
- Seed probes (Wren/Cinder, fixture meta, 520s horizon): seeds 7003/7004/7006/7007/7008/7010/7011/7012/7013 win around 434–439s; 7001 loses at 313.9s; 7009 loses at 301.8s; seed 7005 reports victory at 434.6s with hp=0 (simultaneous death edge — engine resolves a win if the King and timer are cleared; verify live feel).

## 6. Release and compliance

- Bundle `com.lixing.sablewake`; version 1.0 (1); iOS 16.0+; iPhone + iPad; portrait; English only.
- Paid download USD 3.99; no IAP/ads; availability all territories excluding mainland China (CHN).
- Privacy: Data Not Collected; local save only; no tracking; no network code.
- Age rating: 9+ (infrequent/mild cartoon or fantasy violence; infrequent/mild horror/fear themes).
- Pages: `index.html`, `privacy.html`, `support.html` at https://lm203688.github.io/sablewake/.
- CI: `.github/workflows/ci.yml` runs config checks, import, rules tests, UI smoke, icon render, 14 captures, store frame composition and Pages/assets validation.
- iOS build path: Godot 4.8 iOS export → Xcode 27 archive → App Store Connect upload; ASC record and submission are tracked in `RELEASE_STATUS.md` on the release workstation.

## 7. Postmortem

See `docs/POSTMORTEM.md` for the complete pros/cons review, pre-launch hypotheses vs verified facts, the G3 iteration checklist and acceptance gates, and the 7/14/28-day App Store Connect data calibration plan. This section is part of the project delivery document and must be updated once live user data exists; no user metrics have been invented here.