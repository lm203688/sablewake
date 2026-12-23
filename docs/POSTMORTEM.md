# Sablewake: Ember Horde — Development Postmortem & Next-Game Iteration Charter

Status: **completed build 1.0, pre-launch / awaiting App Store Connect review and live users**
Date: 2026-12-23
Scope: Sablewake: Ember Horde (G2 in the current survivor/roguelite slate, after Neon Breach). This document is the project delivery document's “复盘 / Postmortem” chapter. It separates **verified facts** from **pre-launch hypotheses**; no live user metrics exist yet, and none are invented. Live calibration sections are written to be filled from App Store Connect and review/support data at 7 / 14 / 28 days after release.

---

## 1. What shipped (verified facts)

- **Game:** 8:00 gothic survivor (bullet-heaven), one-thumb drag movement, auto-striking relics, Cinder chain explosions, Blaze heat, Wick Burst, 4 bosses at 1:30 / 3:20 / 5:10 / 7:10 (The Hollow Choir, Bone Vicar, The Wax Matriarch, The Unlit King).
- **Content:** 10 base relics + 10 Awakened forms, 10 passive rites, 6 permanent Sanctum tracks × 5 levels, 5 Lamplighters, 10 enemy archetypes, 4 bosses, 3 Threat levels, 14-entry Compendium, 4-page illustrated tutorial, Daily Watch (date seed, streak, daily best), local save/settings/reset, achievements (4).
- **Platform:** Godot 4.8, 360×640 logical portrait, iPhone/iPad, iOS 16+, English only, fully offline, premium $3.99, no ads/IAP/accounts/analytics/tracking.
- **Art & audio:** all gameplay and menu visuals drawn as in-engine vectors; App icon rendered from the in-game lantern emblem; 22 synthesized SFX + 2 looping music beds synthesized on device; only third-party asset is Lato (OFL).
- **Verification:**
  - Rules tests: `RULES PASS: 303 checks, 0 failures`.
  - UI smoke (xvfb, audio enabled): every menu visited; run started; 42 s simulated; level-up 3 choices → picked; pause → abandon → result (19 summary keys) → title; 0 script errors.
  - Capture: 14 raw 720×1280 shots; boss pose seed 7001 Wren/Flame at 431.8 s (Unlit King, 4668 HP, alive); victory pose seed 7006 Wren/Cinder fixture meta at 434.6 s (`fin=true vic=true`, score ≈34,159, 4,798 kills, LV56, 4 bosses, 5 Awakened).
  - Assets: 1024×1024 RGB icon; 16 composed store frames validated at 1320×2868 and 2064×2752; static Pages bundle passes `tools/check_pages.py` (3 pages, 8 gallery images, no scripts/external URLs, no broken links).
  - Pose bug caught and fixed pre-release: the first victory-result capture actually contained a DEFEAT screen (seed 7001 + fixture meta dies at 313.9 s), because the capture script asserted nothing about `victory`. Fixed by picking a winning seed (7006) and printing `fin/vic`; a hard CI assertion on the semantic pose is not yet enforced (G3 item E3/E4).

---

## 2. Strengths (what to keep)

1. **A clear, ownable hook.** “Cinder chains + Awakenings” gives a readable promise (one spark → a dozen explosions → golden relic forms) that is easy to show in 2–3 screenshots and distinct from Neon Breach's SYNC-link deckbuilder.
2. **Identity is coherent end-to-end.** Rose-window/stained-glass title, lantern-and-moth emblem, midnight indigo + ember gold palette, serif-like spaced wordmark, candle/ember particles, boss silhouettes and store frames all read as one gothic product, not a mechanic demo.
3. **Engine purity paid off.** `GameEngine` runs headless without any UI dependency; 303 deterministic checks and seeded `simulate()` made balance probes, screenshot poses and CI possible without an emulator. Finding the 313.9 s vs 434–439 s seed spread was only possible because of this.
4. **In-engine art/audio is viable at premium-looking density.** Custom vector rendering yielded distinctive screens (title, level-up gold card, result, Sanctum, bestiary) and icon for zero asset-licensing cost and zero download weight; procedural audio removed asset pipelines entirely.
5. **Retention hooks in a paid offline game.** Daily Watch (shared date seed + streak), per-character bests, 6-track Sanctum meta, 10 Awakening chases, 14 lore entries, 3 Threat tiers: multiple overlapping goals without servers or accounts.
6. **Layout iteration discipline.** Visual review caught real issues (overlapping best-score/star, threat description/tip collision on Prepare; HUD visible under level-up; result build icons touching labels; empty half of help pages; result dead space) and fixes landed in one pass with fresh captures.
7. **Honest UI density and readability.** Enemy silhouettes are shape-coded as well as colour-coded, HP/HEAT/Boss bars have direct numeric readouts, the Wick Burst seal has a visible recharge ring and pips, and the first-run tutorial is mandatory-once with Skip.
8. **Compliance and store kit were treated as part of development.** Privacy page matches the Data Not Collected label, support page has real answers, store frames carry benefit-led headlines, export preset excludes dev assets, and CI validates copy/config.

## 3. Weaknesses / risks (what hurt or may hurt)

1. **Seed variance may hide a difficulty cliff (hypothesis, needs live play).** Under identical fixture meta, seeds 7001 and 7009 die at ~302–314 s, while 7003–7013 mostly win at ~434–439 s; one probe (7005) recorded victory with hp=0. This is either healthy roguelite variance or a boss/affix spike that is unfair in specific layouts. Auto-pick tests do not equal human play.
2. **Late-game visual clutter.** The 7:12 boss capture is spectacular but dense: boss adds, rings, gem trails, cinder rings, chain lightning, damage numbers and HUD compete in 360×640. A first-time player may lose track of the player silhouette or a dash lane in Eclipse.
3. **Onboarding is still text-first.** Four illustrated pages explain the system, and the first run forces them, but there is no interactive in-field prompt beyond the 16 s touch hint and the Wick Burst seal. “Level 5 + rite 3 = Awakens” is the most missable rule.
4. **Procedural audio is functional, not memorable.** Synth loops are short (8 s) and SFX are simple waveforms; music repetition over 30+ runs could fatigue. Audio was verified only under xvfb with a dummy driver — actual device speakers/headphones and mute-switch behaviour are unverified until TestFlight/device testing.
5. **No preview video, no haptics, no cloud save/sync, no widgets/Game Center.** Store media is stills only. Progress lives on device; device migration depends on backups.
6. **Capture and documentation drift happened.** The victory shot was a defeat for one iteration; the support site initially swapped unlock conditions (Mara/Tobias/Ione) until cross-checked against `data.gd`; the GDD briefly claimed an Eclipse unlock gate that does not exist. Manual copy re-derivation is error-prone — content should be generated from a single source or asserted in CI.
7. **Speculative balance features left little slack.** `simulate()` exists but no automated “20-seed win-rate band” gate ran before submission; balance was tuned by spot probes. If live completion is too low, changes will need a 1.0.1 patch.
8. **Test breadth vs device reality.** Rules + menu smoke + captures do not cover real touch feel, iOS permission/mute state, App Store overlay, memory over a 40-minute session, or iPad-specific layout/letterboxing beyond logic-level stretch behavior.
9. **Portfolio overlap risk.** Sablewake and Neon Breach are both roguelites (different subgenres: survivor vs deckbuilder). A buyer browsing both stores may see similar store-page grammar (hero frame + 8 bullet-heavy benefit frames). Differentiation must stay explicit in screenshots.
10. **Unverified live funnel.** Pre-launch we have zero data on impressions, page views, conversion, downloads, retention, rating or refunds. Every product assumption below is a hypothesis.

---

## 4. Pre-launch hypotheses to test with live data

| # | Hypothesis | Metric / source (App Store Connect, Reviews, Support) | Confirm if | Refute if | Action if refuted |
|---|---|---|---|---|---|
| H1 | The “Cinder chains / gothic survivor” positioning is legible and attractive on the product page. | Impressions → product page views → downloads; conversion rate (page views → downloads) from ASC Sales & Trends / App Analytics. | Page-view conversion ≥ 2.5% on the first 200+ page views, or ≥ 4% overall. | Conversion < 1.5% after 300+ page views. | Replace first two store frames with a cleaner single-focus Cinder explosion + visible “Awaken” card; test subtitle benefits; keep price or trial $2.99 promo. |
| H2 | $3.99 is acceptable for the visible content (10 relics, 10 Awakenings, 5 characters, 4 bosses). | Conversion by price period; units/proceeds; refund count/reasons. | Units grow and refunds < 3% of units. | Refunds ≥ 5% or conversion stalls while impressions grow. | Keep $3.99 if value is read; if price is the blocker, run a limited $2.99 sale and compare page-view conversion, not just units. |
| H3 | Runs are winnable but not trivial for new players; early deaths feel fair. | Review text, support emails, session counts per device/patient; ASC does not expose per-run win rate (offline game, no analytics). | Most reviews/emails describe progress and fair losses; few “impossible”/“confusing” complaints; crash-free. | Repeated “too hard/unfair/confusing” or “too easy/boring” themes; high early uninstalls inferred from session counts (subject to Apple opt-in limits). | 1.0.1: add adaptive assist option (damage/HP modifiers after 2 consecutive defeats before 3:00) and telegraphed boss-slam cues; re-check seed spread with 20-seed sim before tuning. |
| H4 | The first session reaches a level-up and a boss without help. | Support emails; review mentions of controls; session length/count if available. | Few control/tutorial questions; reviews mention builds or bosses. | Questions like “how do I attack / how do I evolve?” dominate support. | 1.0.1: add contextual in-run prompts at first level-up, first relic Lv5, and first burst-ready; shorten tutorial to 3 pages with explicit “Lv 5 + Rite 3” diagram. |
| H5 | Daily Watch + Sanctum create a return habit in an offline game. | Session counts and devices over 7/14/28 days (ASC, if reporting is available); review mentions of “daily”, “streak”, “keeps me coming back”; ratings velocity. | Session count per device grows or remains > 2 in week 1 and reviews cite Daily/Sanctum without prompting. | Flat session counts with high downloads, no organic mentions of Daily/unlocks. | Add local-notification opt-in for Daily Watch reminder and a visible “next Sanctum rite” progress bar on the result screen; consider weekly seeded “Vigil of the Week” with a local badge. |
| H6 | Visual clutter does not prevent reading the boss fight. | Review/support mentions of “can’t see”, difficulty spikes at 7:10, crash-free; compare retention/session of long sessions. | Few visibility complaints; positive mentions of explosions/chaos. | Multiple “can’t see the player/projectiles” reports. | 1.0.1: add “Reduce effects” toggle (fewer particles/numbers, stronger player outline), and a subtle constant player halo at all times in Eclipse. |
| H7 | Store stills are enough to convert without a preview video. | Page-view conversion vs category baseline; ASC product page engagement if shown. | Conversion holds at target in H1. | Conversion below target despite strong impressions, or reviews ask “what is gameplay like?”. | Produce a 20–30 s capture video for the next title before submission; avoid retrofitting unless conversion is clearly weak. |
| H8 | Paid offline, no-IAP positioning remains a selling point. | Review language (“no ads”, “buy once”), units, refunds. | Reviews cite no-ads/premium positively; refunds low. | Reviews complain about price vs “mobile game” expectations; refunds high. | Keep premium stance but sharpen value bullets on first screenshots and add a brief gameplay video; do not add ads/IAP. |

**Important measurement limit.** Because Sablewake is offline with no analytics/accounts, we cannot compute per-run win rate, exact D1/D7 retention, level funnel or session length ourselves. ASC App Analytics metrics depend on Apple's reporting and user sharing choices; Sales & Trends, ratings, reviews, refunds and support emails are the reliable outside signals. Any metric that is unavailable must be recorded as “not available from ASC — do not infer”, not estimated as fact. Device-side local stats (e.g., aggregate counts in the save file) would require adding an opt-in export/screenshot, which violates the no-tracking posture and must not be added secretly.

---

## 5. G3 (next game) iteration checklist and acceptance gates

These are mandatory design-spec inputs for the next title's M0. Read this section before writing G3's rules. Gates are written to be checkable pre-submission.

### A. Gameplay & difficulty (sim-driven)
- [ ] **A1.** Run an automated balance batch of ≥ 20 seeds × each character × each threat on the shipped content with both auto-pick and a scripted dodge bot; record win rate, death time histogram and boss time-to-kill.
- [ ] **A2.** Gate: Wren/Cinder with full meta wins 55–75% of seeds; fresh save (no meta) wins 25–45%; no boss kills > 80% of fresh-save runs; no death before 1:30 on any seed in the starter character's first 20 seeds.
- [ ] **A3.** Gate: max spread of clear time ≤ 60 s across seeds that win; at most 10% of seeds end in a simultaneous win/death state (hp ≤ 0 and victory=true) — if hit, resolve the tie explicitly and test it.
- [ ] **A4.** Add one post-2:30 “relief valve” (extra heart drop or pity scaling) and verify with sim that it narrows worst-seed outcomes without flattening win rate bands.
- [ ] **A5.** If the next game has meta progression: test new-player time-to-first-meta-purchase ≤ 2 runs and full-meta completion between 8–15 hours of simulated runs; no track should dominate picks (pick-rate share each ≤ 35% in a greedy-buy sim).

### B. Visual readability (including colour vision)
- [ ] **B1.** Build a readability checklist per scene: player silhouette has ≥ 4.5:1 contrast against the busiest background frame; enemy projectiles use a hue/shape pair distinct from player projectiles; telegraphs have both shape and timing cue.
- [ ] **B2.** Gate: run the worst-case scene (boss + max adds + all effects) through a greyscale and two colour-vision-deficiency (deuteranopia/protanopia) simulation; player must be identifiable within 1 s in every frame sampled (manual review of ≥ 6 frames, logged).
- [ ] **B3.** Gate: on-screen damage numbers capped (≤ 24) and de-cluttered; a “Reduce effects” toggle exists from 1.0, not patched later; HUD text ≥ 11 logical px with numeric values beside every bar.
- [ ] **B4.** Ensure first 10 seconds of a boss fight are readable: at most one new hazard archetype per 15 s; every new hazard is introduced in Act I or by a dedicated tutorial card before its first lethal use.

### C. Rules clarity & onboarding
- [ ] **C1.** Replace text-first tutorial with at least one *interactive* first-run moment (e.g., guided first level-up or first evolution highlight). Gate: first-run flow can be completed with ≤ 3 short prompts, and a 5-person unmoderated test (or internal fresh-eye walkthrough) reaches first level-up and first Awakening comprehension without external help.
- [ ] **C2.** Every hidden rule that affects a build (evolution condition, resource caps, streak rules, unlock conditions) must be shown in the relevant screen at the moment it matters, not only in a help page.
- [ ] **C3.** Generate all outward-facing copy (site FAQ, support answers, store copy, GDD tables) from `data.gd` or add a CI check that asserts unlock strings, character traits, prices and content counts match code; zero manual re-derivation.
- [ ] **C4.** Help/onboarding text is ≤ grade-8 reading level for instructions; all UI strings have a single spelling convention and are checked by a `check_copy` script for banned words/placeholders.

### D. Retention & hooks
- [ ] **D1.** Ship at least two independent retention loops (e.g., daily seed + meta unlock + per-character mastery) and one long-term goal beyond first victory (e.g., Eclipse clear / all Awakenings).
- [ ] **D2.** Gate: all retention loops work with zero network and zero account; date rollover/streak edge cases covered by tests (same-day repeat, missed day, device clock change, timezone date boundary).
- [ ] **D3.** Result screen always gives a concrete next goal (“N soot to next rite”, “Awaken X next”) measured from the actual save; test for all states including maxed meta.
- [ ] **D4.** Add an opt-in local notification (or in-game daily reminder concept) in the next title only if it respects no-tracking; test opt-out and deny paths.
- [ ] **D5.** Plan a 7/14/28-day review using ASC Sales & Trends, App Analytics where available, reviews, refunds and support emails; write the results into the postmortem and mark verified vs refuted.

### E. Media & store
- [ ] **E1.** Compose 8 iPhone + 8 iPad frames with one benefit per frame, headline ≤ 4 words per line, and the gameplay readable at thumbnail size (test at 200 px wide).
- [ ] **E2.** Include one 20–30 s App Preview video (optional, low-cost capture from the deterministic capture script) or explicitly document why not; if included, test first 3 s hook and keep under ASC size limits.
- [ ] **E3.** Capture script must assert semantic pose (e.g., `victory == true` for victory shot, boss alive for boss shot) and fail CI on mismatch; no screenshot filename may promise a state the capture does not verify.
- [ ] **E4.** CI validates: rules tests, full UI smoke, capture count and semantic pose assertions, store frame dimensions and content, icon size/mode, Pages links and no external/script references.
- [ ] **E5.** Store-frame script reads colors/fonts from a single palette/font config shared with docs so the visual identity cannot drift.

### F. Engineering reuse & QA process
- [ ] **F1.** Extract a shared `ui_kit`/`audio`/capture/smoke template from Neon Breach + Sablewake into a reusable Godot starter before G3; keep game-specific data and draw code separate.
- [ ] **F2.** Keep `GameEngine` headless and free of UI/DisplayServer dependencies; require one-command `simulate()` batch runner for balance, seeds and soak tests.
- [ ] **F3.** Add a soak test (e.g., 30 simulated minutes / repeated restarts) and a memory/leak check; verify 60 fps behavior target on desktop and note device profiling tasks for TestFlight.
- [ ] **F4.** Device QA on at least one physical iPhone and one iPad before submission (or TestFlight internal): audio on/off, mute switch, rotation lock, background/resume, save persistence across force-quit, safe areas/notch overlap, Dynamic Type if used, low-power mode.
- [ ] **F5.** Keep CI under ~15 minutes and cache Godot download if possible; upload screenshots/store frames as artifacts and validate with scripts, never by eyeballing only.
- [ ] **F6.** Keep the pure `UIKit` helper APIs consistent (int font sizes explicitly, avoid passing floats to typed int params; test `--check-only` on every script in CI); add a script-lint step.

### G. Portal, ASC and documentation pitfalls
- [ ] **G1.** Register the bundle ID via API; create the App record in the web UI (API `POST /apps` is 403); privacy questionnaire, availability and internal testers are web-only; cancel regions via DOM checkbox not coordinates.
- [ ] **G2.** Metadata: keywords ≤ 100 chars (a single over-limit PATCH can fail the whole patch and silently drop description — verify with read-back); screenshots use existing slots only (no `APP_IPHONE_69`; 1320×2868 → `APP_IPHONE_67`, 2064×2752 → `APP_IPAD_PRO_3GEN_129`); Apple provides existing slots; `appStoreReviewDetail` must exist before submitting; use the `reviewSubmissions` chain (bind build → create submission → add item → submitted:true).
- [ ] **G3.** Build pipeline: Godot iOS export on CI → Xcode 27 archive/build; Xcode 27 jobs may queue and need polling; never upload before the ASC App record exists; verify build `VALID` before review submission; ITMS-90725 is a future-date warning, not a blocker.
- [ ] **G4.** After approval: run the local Windows backup immediately (source, store shots, metadata, pages, release artifacts into `C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\`, zip + extracted project, update `备份清单.md` and `备份校验.json`, exclude `.git`, `.godot`, build cache and all keys/tokens). Until approval, keep the release copy in `C:\Users\xing\ho-review\...` and do not archive as released.
- [ ] **G5.** Keep a single `RELEASE_STATUS.md` with live ASC IDs, build number, submission ID, price, availability count and next action; never guess state — read back from ASC.
- [ ] **G6.** Sync this postmortem and any live-data calibration updates to the local skill reference before G3 M0; G3 M0 must literally read this checklist and paste the gates into its design spec.

---

## 6. Live data calibration schedule (Sablewake, after approval)

Record actual numbers in a table below when available; do not fabricate. Use the same table for Neon Breach when it goes live.

| Checkpoint | Source | Metrics to record | Decision rule |
|---|---|---|---|
| Day 7 | ASC Sales & Trends / App Analytics (if available), App Store reviews, support inbox | Impressions, product page views, conversion rate, units, proceeds, refunds, average rating + review count, crash rate (if shown), session count/devices, review themes (top 3), support themes (top 3) | If page-view conversion < 1.5% → H1 refuted: revise first 2 screenshots/subtitle first. If crashes ≥ 0.5% or crash-free < 99% → pause marketing, ship 1.0.1 fix. If refunds ≥ 5% → inspect reasons/price (H2). |
| Day 14 | Same + keyword/price notes | Converted units trend, cumulative conversion, refund rate, rating trend, first “impossible/confusing” vs “too easy” themes | If H3/H4 refuted → draft 1.0.1 onboarding + assist toggle; if H5 signal flat → add result-screen next-goal and local daily reminder in 1.0.1. |
| Day 28 | Same | 28-day cumulative units, proceeds, conversion, rating, refunds, session trend (if available), support volume | Decide whether 1.0.1 patch is worth submitting before starting G3 production; fold confirmed lessons into G3 spec and update this postmortem's “Verified facts” section. |

### Current data table (to be filled from ASC; currently empty by design)

| Date | Impressions | Page views | Conversion | Units | Proceeds | Refunds | Rating (count) | Crash-free | Top review theme | Top support theme | Source verified? |
|---|---|---|---|---|---|---|---|---|---|---|---|
| pre-launch | — | — | — | 0 | 0 | 0 | — | — | — | — | ASC pending |

**Neon Breach note.** Neon Breach is `WAITING_FOR_REVIEW` at the time of writing; it has no live user data and is not eligible for the post-approval backup rule yet. The same Day 7/14/28 table must be filled for it when it goes live; this postmortem's G3 gates already include the fixes learned from its submission cycle.

---

## 7. Verified facts vs hypotheses ledger

| Item | Classification | Evidence |
|---|---|---|
| 303/303 rules checks pass; UI smoke passes with 0 script errors; 14 shots captured; 16 store frames + icon + Pages validate. | **Verified** | Local runs 2026-12-23; CI workflow mirrors these steps. |
| Capture previously produced a DEFEAT image named `13_victory.png`; fixed by seed 7006 (`vic=true`). | **Verified** | Capture log `RESULT POSE t=434.6 fin=true vic=true`; old log showed `vic=false` at 313.9 s. |
| Under fixture meta + Wren/Cinder, seed 7001 dies at 313.9 s while seeds 7003–7013 mostly win ~434–439 s; one win at hp=0. | **Verified in simulation** (auto-pick, not human play) | Probe output for seeds 7001, 7003–7013. |
| Procedural audio synthesizes and runs without script errors under xvfb dummy driver. | **Verified in xvfb only** | UI smoke without `--capture` completed; device speaker output unverified. |
| “Cinder chains + gothic survivor” positioning converts well. | **Hypothesis (H1)** | No store impressions or page views exist yet. |
| $3.99 is the right price; retention loops keep players returning; clutter does not block readability; stills suffice without video. | **Hypotheses (H2, H5, H6, H7)** | No live data; do not report as fact. |
| Unlock conditions and character traits on site/GDD match `data.gd` after corrections. | **Verified** | Cross-checked `data.gd`: Mara 3:00, Tobias Awaken once, Ione 6:00, Unlit defeat King; copy corrected. |

---

## 8. One-paragraph handoff to G3

Keep the gothic-or-whatever strong identity and the pure headless engine + deterministic capture/CI culture; fix the four process gaps that cost the most time here: (1) enforce semantic screenshot assertions in CI, (2) run a multi-seed sim balance gate before content lock, (3) make onboarding interactive and put hidden rules at point of use, (4) generate outward copy from code or test it in CI. Design for one clear 3-second visual hook, a visible player silhouette under maximum effect load, a 20–30 s preview video, and a post-approval Day 7/14/28 ASC calibration that replaces hypotheses with measured facts before any balance patch.