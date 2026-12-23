class_name SableData
extends RefCounted
## Sablewake: Ember Horde — single source of truth for content and balance.

const APP_NAME := "Sablewake: Ember Horde"
const SUBTITLE := "A one-thumb gothic survivor"
const BUNDLE_ID := "com.lixing.sablewake"
const VERSION := "1.0"

# Virtual portrait canvas. The UI uses canvas_items stretch with expand aspect.
const VIEW_W := 360.0
const VIEW_H := 640.0
const PLAY_TOP := 66.0
const PLAY_BOTTOM := 622.0
const PLAY_LEFT := 12.0
const PLAY_RIGHT := 348.0

const RUN_DURATION := 480.0
const BOSS_TIMES := [90.0, 200.0, 310.0, 430.0]
const BOSS_ORDER := ["hollow_choir", "bone_vicar", "wax_matriarch", "unlit_king"]
const MAX_ENEMIES := 190
const MAX_WEAPONS := 6
const MAX_PASSIVES := 6
const LEVEL_CAP := 60

const PALETTE := {
	"void": "#0a0c14",
	"ink": "#111522",
	"slate": "#1b2133",
	"fog": "#2b3350",
	"ivory": "#f6ead0",
	"bone": "#d9c8a4",
	"muted": "#9d917d",
	"ember": "#ff8a3d",
	"gold": "#ffc857",
	"crimson": "#e24c57",
	"rose": "#ff6f87",
	"verdigris": "#58d6c2",
	"violet": "#a78bfa",
	"teal": "#2dd4bf",
	"shadow": "#05070d",
}

# ---------------------------------------------------------------------------
# Weapons: 10 archetypes x 5 levels + evolution (paired passive at level 3+).
# kind: bolt | orbit | nova | homing | chain | aura | cone | zone | boomerang | sigil
# ---------------------------------------------------------------------------
const WEAPON_ORDER := [
	"cinder_bolt", "halo_blades", "censer_nova", "moth_swarm", "chain_spark",
	"thorn_hymn", "candle_fan", "glass_rain", "belladonna", "grave_sigil",
]

const WEAPONS := {
	"cinder_bolt": {
		"name": "Cinder Bolt",
		"kind": "bolt",
		"tag": "Ranged",
		"palette": "#ff8a3d",
		"desc": "Lobs a seeking ember at the nearest shade.",
		"dmg": 14.0, "dmg_l": 5.0, "cd": 0.82, "cd_l": 0.05,
		"speed": 330.0, "pierce": 0, "count_by": [1, 1, 2, 2, 3],
		"cinder": 1, "explode": 0.0,
		"evo": "sunlance", "pair": "bellows",
	},
	"sunlance": {
		"name": "Sunlance",
		"kind": "bolt", "tag": "Ranged",
		"palette": "#ffd166",
		"desc": "Piercing lances of dawnfire ignite everything they cross.",
		"dmg": 27.0, "dmg_l": 0.0, "cd": 0.56, "cd_l": 0.0,
		"speed": 430.0, "pierce": 4, "count_by": [2, 2, 2, 2, 2],
		"cinder": 2, "explode": 14.0,
		"evolved": true,
	},
	"halo_blades": {
		"name": "Halo Blades",
		"kind": "orbit",
		"tag": "Orbit",
		"palette": "#58d6c2",
		"desc": "Consecrated blades circle you and carve anything close.",
		"dmg": 10.0, "dmg_l": 4.0, "cd": 0.45, "cd_l": 0.02,
		"radius": 50.0, "radius_l": 3.0, "spin": 2.5,
		"count_by": [2, 2, 3, 3, 4],
		"cinder": 0, "explode": 0.0,
		"evo": "eclipse_crown", "pair": "wax_seal",
	},
	"eclipse_crown": {
		"name": "Eclipse Crown",
		"kind": "orbit", "tag": "Orbit",
		"palette": "#a78bfa",
		"desc": "A ring of eclipsed suns burns a wide halo around you.",
		"dmg": 22.0, "dmg_l": 0.0, "cd": 0.34, "cd_l": 0.0,
		"radius": 68.0, "radius_l": 0.0, "spin": 3.4,
		"count_by": [5, 5, 5, 5, 5],
		"cinder": 1, "explode": 12.0,
		"evolved": true,
	},
	"censer_nova": {
		"name": "Censer Swing",
		"kind": "nova",
		"tag": "Nova",
		"palette": "#ffc857",
		"desc": "Swing a smoking censer in a ring, knocking back the horde.",
		"dmg": 15.0, "dmg_l": 5.0, "cd": 1.55, "cd_l": 0.10,
		"radius": 72.0, "radius_l": 5.0, "knock": 38.0,
		"count_by": [1, 1, 1, 1, 1],
		"cinder": 1, "explode": 0.0,
		"evo": "dawn_censer", "pair": "wide_veil",
	},
	"dawn_censer": {
		"name": "Dawn Censer",
		"kind": "nova", "tag": "Nova",
		"palette": "#ffdfa0",
		"desc": "A sunrise wave that scorches a vast ring and sets shades alight.",
		"dmg": 32.0, "dmg_l": 0.0, "cd": 1.12, "cd_l": 0.0,
		"radius": 112.0, "radius_l": 0.0, "knock": 60.0,
		"count_by": [1, 1, 1, 1, 1],
		"cinder": 2, "explode": 16.0,
		"evolved": true,
	},
	"moth_swarm": {
		"name": "Moth Swarm",
		"kind": "homing",
		"tag": "Homing",
		"palette": "#f4e6c8",
		"desc": "Release pale moths that home in and burst on contact.",
		"dmg": 9.0, "dmg_l": 3.5, "cd": 1.10, "cd_l": 0.07,
		"speed": 165.0, "life": 2.4,
		"count_by": [2, 3, 3, 4, 5],
		"cinder": 0, "explode": 6.0,
		"evo": "seraph_swarm", "pair": "pinion_charm",
	},
	"seraph_swarm": {
		"name": "Seraph Swarm",
		"kind": "homing", "tag": "Homing",
		"palette": "#ffe8b0",
		"desc": "A choir of burning moths, each bursting in a bright little nova.",
		"dmg": 18.0, "dmg_l": 0.0, "cd": 0.82, "cd_l": 0.0,
		"speed": 215.0, "life": 2.8,
		"count_by": [6, 6, 6, 6, 6],
		"cinder": 1, "explode": 18.0,
		"evolved": true,
	},
	"chain_spark": {
		"name": "Chain Spark",
		"kind": "chain",
		"tag": "Chain",
		"palette": "#7dd3fc",
		"desc": "A spark leaps between nearby shades.",
		"dmg": 14.0, "dmg_l": 5.0, "cd": 1.28, "cd_l": 0.08,
		"range": 155.0, "range_l": 8.0, "jumps_by": [2, 2, 3, 3, 4],
		"count_by": [1, 1, 1, 1, 1],
		"cinder": 0, "explode": 0.0,
		"evo": "tempest_choir", "pair": "storm_coil",
	},
	"tempest_choir": {
		"name": "Tempest Choir",
		"kind": "chain", "tag": "Chain",
		"palette": "#bae6fd",
		"desc": "Lightning arcs across the horde and calls down thunder.",
		"dmg": 38.0, "dmg_l": 0.0, "cd": 0.86, "cd_l": 0.0,
		"range": 230.0, "range_l": 0.0, "jumps_by": [6, 6, 6, 6, 6],
		"count_by": [1, 1, 1, 1, 1],
		"cinder": 1, "explode": 15.0,
		"evolved": true,
	},
	"thorn_hymn": {
		"name": "Thorn Hymn",
		"kind": "aura",
		"tag": "Aura",
		"palette": "#e24c57",
		"desc": "A close aura of thorns chews at enemies beside you.",
		"dmg": 6.0, "dmg_l": 2.4, "cd": 0.60, "cd_l": 0.04,
		"radius": 46.0, "radius_l": 3.0,
		"count_by": [1, 1, 1, 1, 1],
		"cinder": 0, "explode": 0.0,
		"evo": "requiem_field", "pair": "iron_rosary",
	},
	"requiem_field": {
		"name": "Requiem Field",
		"kind": "aura", "tag": "Aura",
		"palette": "#ff8a3d",
		"desc": "A wide furnace of hymn-fire that sets every nearby shade alight.",
		"dmg": 15.0, "dmg_l": 0.0, "cd": 0.42, "cd_l": 0.0,
		"radius": 70.0, "radius_l": 0.0,
		"count_by": [1, 1, 1, 1, 1],
		"cinder": 1, "explode": 12.0,
		"evolved": true,
	},
	"candle_fan": {
		"name": "Candle Fan",
		"kind": "cone",
		"tag": "Spread",
		"palette": "#ffb454",
		"desc": "Fan a spread of candle flames in your facing direction.",
		"dmg": 12.0, "dmg_l": 4.5, "cd": 1.45, "cd_l": 0.09,
		"range": 115.0, "range_l": 6.0, "arc": 52.0,
		"count_by": [3, 3, 4, 4, 5],
		"cinder": 0, "explode": 0.0,
		"evo": "pyre_choir", "pair": "moon_dial",
	},
	"pyre_choir": {
		"name": "Pyre Choir",
		"kind": "cone", "tag": "Spread",
		"palette": "#ffd166",
		"desc": "A wide fan of piercing pyre-darts sweeps the field.",
		"dmg": 22.0, "dmg_l": 0.0, "cd": 1.05, "cd_l": 0.0,
		"range": 165.0, "range_l": 0.0, "arc": 135.0,
		"count_by": [7, 7, 7, 7, 7],
		"cinder": 1, "explode": 12.0,
		"evolved": true,
	},
	"glass_rain": {
		"name": "Glass Rain",
		"kind": "zone",
		"tag": "Zone",
		"palette": "#58d6c2",
		"desc": "Shattered glass falls on nearby enemies and burns the ground.",
		"dmg": 14.0, "dmg_l": 4.5, "cd": 1.95, "cd_l": 0.11,
		"radius": 28.0, "radius_l": 2.0, "life": 1.8,
		"count_by": [1, 1, 2, 2, 3],
		"cinder": 0, "explode": 0.0,
		"evo": "winter_peal", "pair": "glass_rosary",
	},
	"winter_peal": {
		"name": "Winter Peal",
		"kind": "zone", "tag": "Zone",
		"palette": "#93e7ff",
		"desc": "Bell-shaped frost craters slow the horde and shatter for heavy damage.",
		"dmg": 26.0, "dmg_l": 0.0, "cd": 1.55, "cd_l": 0.0,
		"radius": 42.0, "radius_l": 0.0, "life": 2.2,
		"count_by": [3, 3, 3, 3, 3],
		"cinder": 1, "explode": 15.0,
		"evolved": true,
	},
	"belladonna": {
		"name": "Belladonna",
		"kind": "boomerang",
		"tag": "Return",
		"palette": "#c084fc",
		"desc": "Hurl a crescent scythe that returns to you, cutting both ways.",
		"dmg": 14.0, "dmg_l": 5.5, "cd": 1.42, "cd_l": 0.09,
		"range": 112.0, "range_l": 8.0, "speed": 235.0,
		"count_by": [1, 1, 1, 2, 2],
		"cinder": 0, "explode": 0.0,
		"evo": "moon_reaper", "pair": "reliquary",
	},
	"moon_reaper": {
		"name": "Moon Reaper",
		"kind": "boomerang", "tag": "Return",
		"palette": "#d8b4fe",
		"desc": "Three moon scythes arc far and wide, trailing cinder-light.",
		"dmg": 28.0, "dmg_l": 0.0, "cd": 1.10, "cd_l": 0.0,
		"range": 155.0, "range_l": 0.0, "speed": 280.0,
		"count_by": [3, 3, 3, 3, 3],
		"cinder": 1, "explode": 16.0,
		"evolved": true,
	},
	"grave_sigil": {
		"name": "Grave Sigil",
		"kind": "sigil",
		"tag": "Trap",
		"palette": "#ff6f87",
		"desc": "Inscribe a rune beneath a shade that detonates after a beat.",
		"dmg": 22.0, "dmg_l": 8.0, "cd": 2.45, "cd_l": 0.16,
		"radius": 34.0, "radius_l": 2.5, "delay": 0.85,
		"count_by": [1, 1, 2, 2, 3],
		"cinder": 1, "explode": 0.0,
		"evo": "sunburst_sigil", "pair": "tallow_heart",
	},
	"sunburst_sigil": {
		"name": "Sunburst Sigil",
		"kind": "sigil", "tag": "Trap",
		"palette": "#ffd166",
		"desc": "Three sun seals detonate in rapid succession, chaining cinder through packs.",
		"dmg": 42.0, "dmg_l": 0.0, "cd": 1.9, "cd_l": 0.0,
		"radius": 50.0, "radius_l": 0.0, "delay": 0.7,
		"count_by": [3, 3, 3, 3, 3],
		"cinder": 2, "explode": 22.0,
		"evolved": true,
	},
}

# ---------------------------------------------------------------------------
# Passives: 10 x 5 levels. Each unlocks one evolution at level 3+.
# ---------------------------------------------------------------------------
const PASSIVE_ORDER := [
	"bellows", "wax_seal", "wide_veil", "pinion_charm", "storm_coil",
	"iron_rosary", "glass_rosary", "moon_dial", "tallow_heart", "reliquary",
]

const PASSIVES := {
	"bellows": {"name": "Bellows", "desc": "+8% damage per level.", "per": 0.08, "kind": "damage", "palette": "#ff8a3d"},
	"wax_seal": {"name": "Wax Seal", "desc": "+9% area per level.", "per": 0.09, "kind": "area", "palette": "#ffc857"},
	"wide_veil": {"name": "Wide Veil", "desc": "+6% move speed per level.", "per": 0.06, "kind": "speed", "palette": "#58d6c2"},
	"pinion_charm": {"name": "Pinion Charm", "desc": "+8% projectile speed per level; +1 projectile at level 5.", "per": 0.08, "kind": "proj_speed", "palette": "#f4e6c8"},
	"storm_coil": {"name": "Storm Coil", "desc": "-6% weapon cooldown per level.", "per": 0.06, "kind": "cooldown", "palette": "#7dd3fc"},
	"iron_rosary": {"name": "Iron Rosary", "desc": "+1 armor every 2 levels, +5 max health per level.", "per": 1.0, "kind": "armor", "palette": "#d9c8a4"},
	"glass_rosary": {"name": "Glass Rosary", "desc": "+20% pickup radius and +5% experience per level.", "per": 0.20, "kind": "magnet", "palette": "#93e7ff"},
	"moon_dial": {"name": "Moon Dial", "desc": "+10% duration and +4% area per level.", "per": 0.10, "kind": "duration", "palette": "#a78bfa"},
	"tallow_heart": {"name": "Tallow Heart", "desc": "+18 max health per level and +0.2 health regen.", "per": 18.0, "kind": "vitality", "palette": "#ff6f87"},
	"reliquary": {"name": "Reliquary", "desc": "+6% critical chance and +8% soot per level.", "per": 0.06, "kind": "crit", "palette": "#ffd166"},
}

# ---------------------------------------------------------------------------
# Characters: locked until their deed is completed.
# ---------------------------------------------------------------------------
const CHARACTER_ORDER := ["wren", "mara", "tobias", "ione", "unlit"]
const CHARACTERS := {
	"wren": {
		"name": "Wren",
		"title": "The Lamplighter",
		"desc": "Balanced and bright. Starts with Cinder Bolt and +10% area.",
		"starter": "cinder_bolt",
		"area_mult": 1.10,
		"unlock": "unlocked",
		"unlock_text": "Available from the first vigil.",
		"palette": "#ffc857",
	},
	"mara": {
		"name": "Mara",
		"title": "The Ashwright",
		"desc": "+18% damage, -10% max health. Starts with Censer Swing.",
		"starter": "censer_nova",
		"damage_mult": 1.18,
		"max_hp_mult": 0.90,
		"unlock": "survive_180",
		"unlock_text": "Survive 3:00 in any vigil.",
		"palette": "#ff8a3d",
	},
	"tobias": {
		"name": "Tobias",
		"title": "The Bellringer",
		"desc": "-14% cooldowns, +15% projectile speed, -10% health. Starts with Chain Spark.",
		"starter": "chain_spark",
		"cooldown_mult": 0.86,
		"proj_speed_mult": 1.15,
		"max_hp_mult": 0.90,
		"unlock": "evolve_once",
		"unlock_text": "Evolve any weapon once.",
		"palette": "#7dd3fc",
	},
	"ione": {
		"name": "Sister Ione",
		"title": "The Reliquary",
		"desc": "+2 armor, +25% pickup radius and experience, -8% move speed. Starts with Thorn Hymn.",
		"starter": "thorn_hymn",
		"armor_bonus": 2.0,
		"magnet_mult": 1.25,
		"xp_mult": 1.25,
		"speed_mult": 0.92,
		"unlock": "survive_360",
		"unlock_text": "Survive 6:00 in any vigil.",
		"palette": "#e24c57",
	},
	"unlit": {
		"name": "The Unlit",
		"title": "Crownless",
		"desc": "+25% cinder chain radius, +1 burst charge, -10% health. Starts with Grave Sigil.",
		"starter": "grave_sigil",
		"cinder_radius_mult": 1.25,
		"burst_bonus": 1,
		"max_hp_mult": 0.90,
		"unlock": "defeat_unlit_king",
		"unlock_text": "Defeat The Unlit King.",
		"palette": "#a78bfa",
	},
}

# ---------------------------------------------------------------------------
# Enemies and bosses.
# behavior: chase | zigzag | ranged | dash | orbit_ranged
# ---------------------------------------------------------------------------
const ENEMY_DEFS := {
	"mote": {"name": "Mote", "hp": 11.0, "speed": 64.0, "dmg": 4.0, "radius": 6.0, "xp": 1, "shape": "mote", "color": "#d9c8a4", "behavior": "zigzag"},
	"husk": {"name": "Husk", "hp": 26.0, "speed": 41.0, "dmg": 7.0, "radius": 9.0, "xp": 2, "shape": "husk", "color": "#8b8aa0", "behavior": "chase"},
	"wretch": {"name": "Wretch", "hp": 17.0, "speed": 80.0, "dmg": 5.0, "radius": 7.0, "xp": 2, "shape": "wretch", "color": "#b08fa8", "behavior": "zigzag"},
	"bloat": {"name": "Bloat", "hp": 82.0, "speed": 28.0, "dmg": 11.0, "radius": 15.0, "xp": 6, "shape": "bloat", "color": "#7e8f6e", "behavior": "chase"},
	"knight": {"name": "Grave Knight", "hp": 58.0, "speed": 38.0, "dmg": 9.0, "radius": 11.0, "xp": 5, "shape": "knight", "color": "#7b8aa8", "behavior": "chase", "armor": 2.0},
	"spitter": {"name": "Bell Spitter", "hp": 31.0, "speed": 34.0, "dmg": 6.0, "radius": 9.0, "xp": 4, "shape": "spitter", "color": "#c9a36b", "behavior": "ranged", "shot_dmg": 7.0, "shot_cd": 2.3},
	"dasher": {"name": "Cinder Dasher", "hp": 38.0, "speed": 52.0, "dmg": 10.0, "radius": 9.0, "xp": 4, "shape": "dasher", "color": "#ff8a3d", "behavior": "dash", "dash_cd": 2.6},
	"splitter": {"name": "Splitter", "hp": 49.0, "speed": 36.0, "dmg": 7.0, "radius": 12.0, "xp": 4, "shape": "splitter", "color": "#9d7fa8", "behavior": "chase", "split": 2},
	"eater": {"name": "Lamp Eater", "hp": 72.0, "speed": 46.0, "dmg": 9.0, "radius": 11.0, "xp": 6, "shape": "eater", "color": "#ffc857", "behavior": "orbit_ranged", "shot_dmg": 6.0, "shot_cd": 3.0},
	"gargoyle": {"name": "Gargoyle", "hp": 120.0, "speed": 42.0, "dmg": 12.0, "radius": 13.0, "xp": 10, "shape": "gargoyle", "color": "#68758f", "behavior": "ranged", "shot_dmg": 8.0, "shot_cd": 2.8},
}

const BOSS_DEFS := {
	"hollow_choir": {
		"name": "The Hollow Choir", "title": "First Bell", "hp": 620.0, "speed": 30.0, "dmg": 14.0, "radius": 24.0, "xp": 40,
		"soot": 12, "shape": "choir", "color": "#c9a36b", "abilities": ["summon", "ring"],
	},
	"bone_vicar": {
		"name": "Bone Vicar", "title": "Second Bell", "hp": 1120.0, "speed": 34.0, "dmg": 14.0, "radius": 27.0, "xp": 60,
		"soot": 24, "shape": "vicar", "color": "#9d8a75", "abilities": ["dash", "fan"],
	},
	"wax_matriarch": {
		"name": "The Wax Matriarch", "title": "Third Bell", "hp": 1980.0, "speed": 29.0, "dmg": 16.0, "radius": 31.0, "xp": 90,
		"soot": 40, "shape": "matriarch", "color": "#f0c27b", "abilities": ["summon", "puddles", "ring"],
	},
	"unlit_king": {
		"name": "The Unlit King", "title": "Last Bell", "hp": 3600.0, "speed": 39.0, "dmg": 19.0, "radius": 35.0, "xp": 150,
		"soot": 80, "shape": "king", "color": "#a78bfa", "abilities": ["ring", "dash", "summon", "fan"],
	},
}

# Spawn table: [from_seconds, enemy_id, weight].
const SPAWN_TABLE := [
	[0.0, "mote", 7.0], [0.0, "husk", 4.0],
	[28.0, "wretch", 4.0], [42.0, "splitter", 2.2],
	[62.0, "bloat", 1.5], [78.0, "spitter", 1.8],
	[120.0, "knight", 1.8], [138.0, "dasher", 1.5],
	[176.0, "eater", 1.3], [210.0, "gargoyle", 1.0],
]

# Difficulty / threat tiers.
const THREATS := [
	{"id": "cinder", "name": "Cinder", "desc": "The intended first watch.", "hp_mult": 1.0, "dmg_mult": 1.0, "soot_mult": 1.0, "spawn_mult": 1.0},
	{"id": "flame", "name": "Flame", "desc": "Faster horde, +35% enemy health, +50% soot.", "hp_mult": 1.35, "dmg_mult": 1.12, "soot_mult": 1.5, "spawn_mult": 1.18},
	{"id": "eclipse", "name": "Eclipse", "desc": "+80% enemy health, +25% damage, doubles soot.", "hp_mult": 1.8, "dmg_mult": 1.25, "soot_mult": 2.0, "spawn_mult": 1.32},
]

# Meta progression: 6 tracks x 5 rites, costs grow.
const META_COSTS := [25, 55, 95, 150, 220]
const META_ORDER := ["kindling", "pace", "vitality", "greed", "grace", "fortune"]
const META_DEFS := {
	"kindling": {"name": "Kindling", "desc": "+4% damage per rite.", "per_level": 0.04, "palette": "#ff8a3d"},
	"pace": {"name": "Pilgrim Pace", "desc": "+3% move speed per rite.", "per_level": 0.03, "palette": "#58d6c2"},
	"vitality": {"name": "Deep Lungs", "desc": "+10 max health per rite.", "per_level": 10.0, "palette": "#ff6f87"},
	"greed": {"name": "Gleaning", "desc": "+6% experience per rite.", "per_level": 0.06, "palette": "#93e7ff"},
	"grace": {"name": "Last Rites", "desc": "+1 armor every 2 rites and +6% burst charge rate.", "per_level": 0.06, "palette": "#ffc857"},
	"fortune": {"name": "Sootfall", "desc": "+8% soot earned per rite.", "per_level": 0.08, "palette": "#a78bfa"},
}

# Narrative lines shown on run start / boss arrival / result.
const LINES_INTRO := [
	"The last ember is yours to carry.",
	"Hold the dark to the edge of morning.",
	"Every shade remembers a name. Burn brighter.",
]
const BOSS_LINES := {
	"hollow_choir": "THE HOLLOW CHOIR DESCENDS",
	"bone_vicar": "BONE VICAR TOLLS THE SECOND BELL",
	"wax_matriarch": "THE WAX MATRIARCH RISES",
	"unlit_king": "THE UNLIT KING COMES FOR THE FLAME",
}
const VICTORY_LINES := [
	"Dawn breaks over Sablewake.",
	"The bells fall silent. The ember holds.",
]
const DEFEAT_LINES := [
	"The dark takes the lantern.",
	"A colder watch begins.",
]
const TIPS := [
	"Drag anywhere to move; your relics strike on their own.",
	"Pick one upgrade each level. Six relics and six rites is a full build.",
	"At level 5, pair a relic with its linked rite (level 3+) to Awaken it.",
	"Kills stoke your Blaze meter. Higher Blaze burns harder.",
	"Tap the ember seal to unleash Wick Burst and push back a crowd.",
	"Shades marked with cinder explode when they fall, igniting nearby foes.",
]
const HELP_PAGES := [
	{"title": "HOLD THE NIGHT", "body": "You are Sablewake's last Lamplighter. Survive the horde until the Unlit King falls.\n\nDrag anywhere on the field to move. Your relics aim and strike on their own. You do not need to tap enemies."},
	{"title": "CINDER CHAINS", "body": "Many relics apply Cinder. When a marked shade dies it bursts, scorching nearby enemies and spreading Cinder to them.\n\nA dense pack can cascade from one death into a dozen explosions. Build for area and cinder to ride the chain."},
	{"title": "AWAKEN RELICS", "body": "Level a relic to 5, then raise its linked rite to 3 or higher. On your next level-up the Awakened form appears as a golden card.\n\nCheck the Compendium to see every pairing. A maximised build uses six relics and six rites."},
	{"title": "THE WICK & THE BLAZE", "body": "Kills stoke Blaze, boosting your damage; taking a hit cools it. Tap the ember seal at bottom-right to spend a burst charge, scorching a wide ring and briefly warding off harm.\n\nElites and bosses drop hearts and caches. Collect them."},
]

const CATALOG_CREDITS := "Sablewake: Ember Horde is a premium offline game. No ads. No in-app purchases. No account. No tracking."

static func threat_index(id: String) -> int:
	for i in range(THREATS.size()):
		if THREATS[i]["id"] == id:
			return i
	return 0

static func weapon_def(id: String) -> Dictionary:
	return WEAPONS.get(id, {})

static func passive_def(id: String) -> Dictionary:
	return PASSIVES.get(id, {})

static func character_def(id: String) -> Dictionary:
	return CHARACTERS.get(id, CHARACTERS["wren"])

static func meta_cost(level: int) -> int:
	if level < 0 or level >= META_COSTS.size():
		return 0
	return META_COSTS[level]

static func format_time(seconds: float) -> String:
	var s: int = int(max(0.0, seconds))
	return "%d:%02d" % [s / 60, s % 60]

static func format_number(n: int) -> String:
	var s := str(n)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out