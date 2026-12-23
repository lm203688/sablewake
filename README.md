# SABLEWAKE: EMBER HORDE

A premium, offline, single-player gothic survivor (bullet-heaven roguelite) for iPhone and iPad, built with Godot 4.8.

- **Hook:** Cinder chains — marked enemies explode on death and spread Cinder, turning a dense pack into cascading explosions while relics auto-strike with one-thumb movement.
- **Run:** 8:00 watch, 4 bosses at 1:30 / 3:20 / 5:10 / 7:10, 10 base relics + 10 Awakened forms, 10 rites, 5 Lamplighters, 10 enemy types, 3 Threat levels.
- **Modes:** Vigil (main run), Daily Watch (fixed date seed + streak + daily best), Sanctum (6 permanent Ember Rites), Compendium (relics / rites / 14-entry bestiary), Settings, 4-page How to Play.
- **Monetisation:** Paid download ($3.99). No ads, no IAP, no accounts, no analytics, fully offline.
- **Languages:** English only. iPhone and iPad (portrait, 360×640 logical canvas stretched to device), iOS 16+.
- **Art & audio:** 100% in-engine vector drawing and procedural audio synthesis; only bundled asset is the Lato font (OFL) and the rendered App icon.

## Repository layout

```
project.godot               Godot project (360x640 base, canvas_items/expand, GL Compatibility)
export_presets.cfg          iOS preset (com.lixing.sablewake, min iOS 16.0, team 98KA35Y747)
scenes/Sablewake.tscn       Main scene (one Control driven by scripts/main.gd)
scripts/                    data.gd, engine.gd, save.gd, main.gd, field_view.gd, menu_view.gd, hud_view.gd, ui_kit.gd, audio.gd
scripts/capture_shots.gd    14-pose screenshot driver (720x1280 via --capture)
scripts/render_icon.gd      1024x1024 App icon renderer
assets/icon.png             1024 RGB App icon (rendered from the in-game lantern emblem)
assets/fonts/               Lato Regular / Semibold / Bold + OFL licence
tests/test_rules.gd         Deterministic rules/save/daily coverage (303 checks)
tests/smoke_ui.gd           End-to-end UI smoke driver (title → prepare → daily → sanctum → compendium → settings → help → run → level-up → pause → result → title)
tools/make_store_shots.py   Composes 8 iPhone 6.9" + 8 iPad 13" App Store frames
tools/check_pages.py        Validates Pages bundle, icon and store frame dimensions
shots/                      14 raw 720x1280 captures (01_title … 14_pause)
store/                      16 composed App Store frames (iphone-01…08, ipad-01…08)
web/                        Web-optimised gallery shots + 256 icon for GitHub Pages
index.html, privacy.html, support.html   Static GitHub Pages site
docs/                       GDD.md, APP_STORE_METADATA_DRAFT.md, POSTMORTEM.md
.github/workflows/ci.yml    Rules tests, UI smoke, icon, screenshots, store frames, Pages validation
```

## Local verification

```bash
GODOT=/path/to/Godot_v4.8-stable_linux.x86_64
$GODOT --headless --path . --import
$GODOT --headless --path . --script tests/test_rules.gd          # RULES PASS: 303 checks, 0 failures

xvfb-run -a -s "-screen 0 720x1280x24" $GODOT --path . --resolution 360x640 --script tests/smoke_ui.gd -- --capture

xvfb-run -a -s "-screen 0 1024x1024x24" $GODOT --path . --resolution 1024x1024 --script scripts/render_icon.gd
xvfb-run -a -s "-screen 0 1440x2560x24" $GODOT --path . --resolution 720x1280 --script scripts/capture_shots.gd -- --capture
python3 tools/make_store_shots.py shots store
python3 tools/check_pages.py
```

## Release

- Bundle: `com.lixing.sablewake` · Version 1.0 · Build 1 (Xcode 27 / iOS 27 SDK channel)
- Pages: https://lm203688.github.io/sablewake/ · `/privacy.html` · `/support.html`
- App Store availability excludes mainland China; all other regions enabled.
- Privacy: Data Not Collected. Age rating: 9+ (mild fantasy violence / mild horror themes, no gambling, no web access).
- App Store Connect record, build upload and review submission status are tracked in `RELEASE_STATUS.md` (maintained on the release workstation, not in this repo).

## Design docs

- `docs/GDD.md` — rules, content tables, progression and technical architecture.
- `docs/APP_STORE_METADATA_DRAFT.md` — store copy, review notes and screenshot plan.
- `docs/POSTMORTEM.md` — development postmortem with pre-launch hypotheses, next-game (G3) iteration checklist and acceptance gates, plus the 7/14/28-day App Store Connect data calibration plan.