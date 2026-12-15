extends Node
# Static game data: creatures, skills, relics, gear, levels, feats.

const VERSION := "0.1.0"
const VERSION_CODE := 1
const REPO := "syvmar/tw-dev-8k3q"

# ---------- creatures ----------
# move: chase | keep | still | drift | flee | heal
# atk kinds: arc (cone in front), ring (circle around self), line (long beam toward player),
#   charge (rush along a lane), burst (explode around self, dies), blast (circle on the player's spot),
#   grab (hold the player, then squeeze), cross (four beams), none
var FOES := {
	"crab": {"n": "Crab", "hp": 28, "spd": 2.6, "r": 0.55, "xp": 1, "pearl": 1, "move": "chase",
		"atk": {"k": "arc", "rng": 1.7, "w": 100.0, "wind": 0.6, "cd": 1.6, "dmg": 9},
		"d": "Scuttles up and pinches the area in front of it."},
	"eel": {"n": "Eel", "hp": 20, "spd": 2.4, "r": 0.5, "xp": 1, "pearl": 2, "move": "keep", "keep": 6.0,
		"atk": {"k": "line", "rng": 9.0, "w": 0.7, "wind": 0.9, "cd": 3.0, "dmg": 12},
		"d": "Keeps its distance and zaps a long straight line."},
	"puff": {"n": "Puffer", "hp": 16, "spd": 3.4, "r": 0.5, "xp": 1, "pearl": 1, "move": "chase",
		"atk": {"k": "burst", "rng": 1.4, "w": 2.4, "wind": 0.8, "cd": 99.0, "dmg": 22},
		"d": "Rushes in, swells and bursts. Get clear before it pops."},
	"urchin": {"n": "Urchin", "hp": 40, "spd": 0.0, "r": 0.55, "xp": 2, "pearl": 2, "move": "still",
		"atk": {"k": "ring", "rng": 2.6, "w": 2.6, "wind": 0.9, "cd": 2.6, "dmg": 10},
		"d": "Never moves. Spikes everything around it every few seconds."},
	"jelly": {"n": "Jelly", "hp": 18, "spd": 1.9, "r": 0.5, "xp": 1, "pearl": 2, "move": "drift",
		"atk": {"k": "ring", "rng": 1.6, "w": 1.6, "wind": 0.6, "cd": 1.8, "dmg": 8},
		"d": "Drifts toward you and stings all around it."},
	"star": {"n": "Sea star", "hp": 30, "spd": 1.8, "r": 0.55, "xp": 1, "pearl": 2, "move": "chase", "split": 2,
		"atk": {"k": "ring", "rng": 1.7, "w": 1.7, "wind": 0.7, "cd": 2.0, "dmg": 9},
		"d": "Creeps up and slaps all around it. Splits in two when it dies."},
	"mantis": {"n": "Mantis shrimp", "hp": 34, "spd": 2.8, "r": 0.55, "xp": 2, "pearl": 3, "move": "chase",
		"atk": {"k": "arc", "rng": 2.2, "w": 60.0, "wind": 0.45, "cd": 2.4, "dmg": 16, "knock": 4.0},
		"d": "Winds up a fast punch that knocks you back."},
	"shrimp": {"n": "Cleaner shrimp", "hp": 14, "spd": 3.0, "r": 0.45, "xp": 2, "pearl": 3, "move": "heal",
		"atk": {"k": "heal", "rng": 4.0, "w": 0.0, "wind": 0.0, "cd": 1.0, "dmg": 6},
		"d": "Never attacks. Heals hurt enemies nearby and keeps away from you. Take it out first."},
	"octo": {"n": "Octopus", "hp": 40, "spd": 2.3, "r": 0.6, "xp": 2, "pearl": 4, "move": "chase",
		"atk": {"k": "grab", "rng": 1.6, "w": 0.0, "wind": 0.5, "cd": 3.5, "dmg": 18, "hold": 1.2},
		"d": "Grabs you when you get close. While held you can't swim, then it squeezes."},
	"brute": {"n": "Shellback", "hp": 90, "spd": 1.4, "r": 0.8, "xp": 3, "pearl": 3, "move": "chase",
		"atk": {"k": "arc", "rng": 2.6, "w": 150.0, "wind": 1.0, "cd": 2.4, "dmg": 20},
		"d": "Slow and heavy. Slams a wide arc in front of it."},
	"cuda": {"n": "Barracuda", "hp": 30, "spd": 2.6, "r": 0.55, "xp": 2, "pearl": 3, "move": "keep", "keep": 5.0,
		"atk": {"k": "charge", "rng": 8.0, "w": 0.9, "wind": 0.7, "cd": 3.0, "dmg": 16},
		"d": "Lines up, then charges straight down the lane."},
	"angler": {"n": "Lanternfish", "hp": 30, "spd": 2.0, "r": 0.55, "xp": 2, "pearl": 3, "move": "keep", "keep": 7.0,
		"atk": {"k": "blast", "rng": 10.0, "w": 2.0, "wind": 1.0, "cd": 3.2, "dmg": 14},
		"d": "Keeps its distance and flashes a wide circle where you stand."},
	"worm": {"n": "Vent worm", "hp": 50, "spd": 0.0, "r": 0.5, "xp": 2, "pearl": 3, "move": "still",
		"atk": {"k": "cross", "rng": 7.0, "w": 0.8, "wind": 1.0, "cd": 3.0, "dmg": 14},
		"d": "Lives in a tube. Blasts scalding water out in a cross."},
	"turtle": {"n": "Basalt turtle", "hp": 120, "spd": 1.2, "r": 0.8, "xp": 3, "pearl": 4, "move": "chase", "armor": 0.5,
		"atk": {"k": "arc", "rng": 1.9, "w": 90.0, "wind": 0.8, "cd": 2.2, "dmg": 18},
		"d": "Its shell halves all damage. Slow, and bites hard."},
	"gold": {"n": "Treasure crab", "hp": 40, "spd": 3.6, "r": 0.5, "xp": 3, "pearl": 25, "move": "flee",
		"atk": {"k": "none"}, "d": "Runs from you and digs away after a while. Catch it for pearls."},
	# bosses
	"king": {"n": "The Crab King", "hp": 1600, "spd": 1.8, "r": 1.6, "xp": 40, "pearl": 40, "move": "chase", "boss": true,
		"d": "Crushes everything around it, fires bubble jets and calls crabs. Enraged at half health."},
	"storm": {"n": "The Storm Mother", "hp": 1800, "spd": 2.4, "r": 1.5, "xp": 45, "pearl": 50, "move": "drift", "boss": true,
		"d": "Arcs lightning in long lines, rains sparks and blinks away after striking."},
	"maw": {"n": "The Drowned Maw", "hp": 2400, "spd": 0.0, "r": 2.0, "xp": 55, "pearl": 70, "move": "still", "boss": true,
		"d": "Too big to move. Sweeps beams across the floor, bites near it and calls the deep."},
	"kraken": {"n": "The Abyssal Kraken", "hp": 2600, "spd": 0.0, "r": 2.0, "xp": 60, "pearl": 80, "move": "still", "boss": true,
		"d": "Raises tentacles that grab and crush. Destroying tentacles tears at the Kraken."},
	"forge": {"n": "The Cinder Colossus", "hp": 2800, "spd": 0.0, "r": 2.1, "xp": 60, "pearl": 85, "move": "still", "boss": true,
		"d": "Its shell halves damage, except right after it erupts. Raises vent worms."},
	"tent": {"n": "Kraken tentacle", "hp": 120, "spd": 0.0, "r": 0.6, "xp": 2, "pearl": 0, "move": "still",
		"atk": {"k": "grab", "rng": 2.0, "w": 0.0, "wind": 0.6, "cd": 3.0, "dmg": 16, "hold": 1.0},
		"d": "Rooted. Grabs you when you get close."},
}

# group skins: names per themed group
var SKIN := {
	"lava": {"crab": "Magma crab", "eel": "Lava eel", "puff": "Ember puffer", "urchin": "Cinder urchin", "jelly": "Flame jelly", "star": "Lava star", "mantis": "Magma mantis", "octo": "Magma octopus", "brute": "Obsidian shellback", "cuda": "Fire barracuda", "angler": "Ash lanternfish", "shrimp": "Ember shrimp", "king": "The Magma King", "storm": "The Ash Mother", "maw": "The Molten Maw", "kraken": "The Magma Kraken"},
	"grass": {"crab": "Moss crab", "eel": "Grass snake", "puff": "Puffball", "urchin": "Thorn urchin", "jelly": "Spore jelly", "star": "Bramble star", "mantis": "Leaf mantis", "octo": "Vine octopus", "brute": "Mossback", "cuda": "Thorn darter", "angler": "Glowbug", "shrimp": "Leaf shrimp", "worm": "Burrow worm", "turtle": "Moss turtle", "king": "The Thorn King", "storm": "The Thunder Mother", "maw": "The Bramble Maw", "kraken": "The Root Kraken", "forge": "The Mossy Colossus"},
	"sand": {"crab": "Sand crab", "eel": "Sand eel", "puff": "Dust puffer", "urchin": "Cactus urchin", "jelly": "Sand jelly", "star": "Desert star", "mantis": "Dune mantis", "octo": "Dune octopus", "brute": "Sandback", "cuda": "Dune darter", "angler": "Sun lantern", "shrimp": "Scarab", "worm": "Sandworm", "turtle": "Dune tortoise", "king": "The Dune King", "storm": "The Dust Mother", "maw": "The Sand Maw", "kraken": "The Sand Kraken", "forge": "The Sandstone Colossus"},
}

# ---------- themed groups and levels ----------
var GROUPS := [
	{"n": "The Ocean", "skin": "", "water": true},
	{"n": "The Fire Reaches", "skin": "lava", "water": false},
	{"n": "The Wilds", "skin": "grass", "water": false},
	{"n": "The Dunes", "skin": "sand", "water": false},
]

# biome looks: ground colors, fog, light
var BIOMES := {
	"shallows": {"g1": Color(0.75, 0.68, 0.5), "g2": Color(0.45, 0.55, 0.5), "fog": Color(0.05, 0.32, 0.42), "sun": Color(0.85, 1.0, 1.0), "amb": Color(0.25, 0.55, 0.65), "rock": Color(0.35, 0.38, 0.42), "deco": ["kelp", "coral", "shell", "rock"], "caustic": 1.0, "water": true},
	"coral": {"g1": Color(0.82, 0.7, 0.62), "g2": Color(0.55, 0.42, 0.5), "fog": Color(0.12, 0.18, 0.4), "sun": Color(1.0, 0.9, 1.0), "amb": Color(0.45, 0.4, 0.7), "rock": Color(0.5, 0.3, 0.4), "deco": ["coral", "coral", "fan", "shell", "rock"], "caustic": 0.8, "water": true},
	"abyss": {"g1": Color(0.22, 0.24, 0.3), "g2": Color(0.1, 0.12, 0.2), "fog": Color(0.01, 0.03, 0.09), "sun": Color(0.45, 0.6, 1.0), "amb": Color(0.1, 0.16, 0.35), "rock": Color(0.14, 0.15, 0.2), "deco": ["shroom", "bone", "rock", "kelp"], "caustic": 0.2, "water": true},
	"vents": {"g1": Color(0.3, 0.2, 0.17), "g2": Color(0.14, 0.09, 0.08), "fog": Color(0.12, 0.05, 0.03), "sun": Color(1.0, 0.7, 0.5), "amb": Color(0.45, 0.22, 0.15), "rock": Color(0.12, 0.1, 0.1), "deco": ["chimney", "rock", "bone"], "caustic": 0.3, "water": true},
	"magma": {"g1": Color(0.2, 0.15, 0.13), "g2": Color(0.08, 0.06, 0.06), "fog": Color(0.2, 0.06, 0.02), "sun": Color(1.0, 0.65, 0.45), "amb": Color(0.5, 0.2, 0.12), "rock": Color(0.1, 0.08, 0.08), "deco": ["rock", "chimney", "crystal"], "caustic": 0.0, "water": false, "lava": true},
	"meadow": {"g1": Color(0.36, 0.55, 0.22), "g2": Color(0.22, 0.38, 0.14), "fog": Color(0.55, 0.7, 0.75), "sun": Color(1.0, 0.95, 0.8), "amb": Color(0.45, 0.55, 0.6), "rock": Color(0.45, 0.45, 0.42), "deco": ["tree", "bush", "flower", "rock"], "caustic": 0.0, "water": false},
	"dunes": {"g1": Color(0.88, 0.72, 0.48), "g2": Color(0.7, 0.52, 0.32), "fog": Color(0.85, 0.72, 0.55), "sun": Color(1.0, 0.92, 0.75), "amb": Color(0.6, 0.5, 0.45), "rock": Color(0.62, 0.45, 0.32), "deco": ["cactus", "pillar", "rock", "bones"], "caustic": 0.0, "water": false},
}

var LEVELS := [
	{"n": "The Shallows", "g": 0, "b": "shallows", "f": 10, "boss": ["king", "storm"], "pool": ["crab", "crab", "eel", "puff", "urchin", "star"]},
	{"n": "Coral Gardens", "g": 0, "b": "coral", "f": 12, "boss": ["king", "maw"], "pool": ["crab", "eel", "puff", "urchin", "jelly", "star", "brute", "shrimp"]},
	{"n": "Kelp Forest", "g": 0, "b": "shallows", "f": 14, "boss": ["storm", "king", "maw"], "pool": ["crab", "eel", "puff", "jelly", "star", "cuda", "mantis", "octo", "shrimp"]},
	{"n": "The Abyss", "g": 0, "b": "abyss", "f": 15, "boss": ["king", "storm", "kraken"], "pool": ["eel", "puff", "jelly", "brute", "cuda", "angler", "urchin", "octo", "shrimp", "mantis"]},
	{"n": "Thermal Deep", "g": 0, "b": "abyss", "f": 16, "boss": ["maw", "kraken", "forge"], "pool": ["eel", "jelly", "angler", "octo", "cuda", "brute", "worm", "turtle", "mantis", "shrimp"]},
	{"n": "Ember Vents", "g": 1, "b": "vents", "f": 15, "boss": ["king", "kraken", "forge"], "pool": ["cuda", "angler", "octo", "brute", "urchin", "jelly", "eel", "worm", "worm", "turtle", "turtle", "shrimp", "mantis"]},
	{"n": "Magma Rift", "g": 1, "b": "magma", "f": 18, "boss": ["king", "storm", "kraken", "forge"], "pool": ["crab", "puff", "eel", "worm", "worm", "turtle", "brute", "mantis", "urchin", "shrimp", "cuda"]},
	{"n": "Cinder Falls", "g": 1, "b": "magma", "f": 18, "boss": ["maw", "forge", "king", "kraken"], "pool": ["jelly", "angler", "worm", "turtle", "brute", "cuda", "octo", "mantis", "star", "shrimp"]},
	{"n": "Cooling Crust", "g": 1, "b": "magma", "f": 20, "boss": ["storm", "forge", "maw", "kraken"], "pool": ["crab", "star", "brute", "turtle", "worm", "mantis", "puff", "octo", "shrimp"]},
	{"n": "Fern Hollow", "g": 2, "b": "meadow", "f": 18, "boss": ["king", "storm", "maw", "king"], "pool": ["crab", "crab", "star", "puff", "mantis", "urchin", "shrimp"]},
	{"n": "Wild Meadow", "g": 2, "b": "meadow", "f": 20, "boss": ["storm", "king", "kraken", "maw"], "pool": ["crab", "star", "mantis", "brute", "puff", "octo", "jelly", "shrimp", "urchin"]},
	{"n": "Old Grove", "g": 2, "b": "meadow", "f": 22, "boss": ["king", "kraken", "storm", "kraken"], "pool": ["octo", "octo", "angler", "jelly", "mantis", "brute", "star", "shrimp", "eel"]},
	{"n": "Dry Steppe", "g": 2, "b": "meadow", "f": 22, "boss": ["maw", "king", "forge", "storm"], "pool": ["crab", "brute", "turtle", "mantis", "cuda", "star", "urchin", "shrimp", "puff"]},
	{"n": "Dune Coast", "g": 3, "b": "dunes", "f": 22, "boss": ["king", "maw", "storm", "maw"], "pool": ["crab", "crab", "worm", "turtle", "cuda", "urchin", "eel", "shrimp"]},
	{"n": "Sunscorch Ruins", "g": 3, "b": "dunes", "f": 24, "boss": ["king", "forge", "storm", "kraken", "forge"], "pool": ["worm", "turtle", "brute", "mantis", "cuda", "angler", "urchin", "eel", "shrimp", "octo"]},
	{"n": "Glass Desert", "g": 3, "b": "dunes", "f": 25, "boss": ["storm", "maw", "kraken", "forge", "maw"], "pool": ["worm", "turtle", "brute", "mantis", "cuda", "angler", "jelly", "eel", "octo", "shrimp", "puff", "star"]},
]

func _ready() -> void:
	# floors and boss floors per level, difficulty ramps (d0 at floor 1, d1 at last floor)
	for i in LEVELS.size():
		var L: Dictionary = LEVELS[i]
		var n: int = int(round(L.f / 5.0))
		L.floors = max(6, int(round(L.f * 0.7)))
		L.bf = {}
		for k in range(1, n + 1):
			L.bf[int(round(L.floors * k / float(n)))] = L.boss[k - 1]
		L.d0 = 1.0 + i * 0.7
		L.d1 = 10.0 + i * 2.2

func foe_name(t: String, skin: String) -> String:
	if skin != "" and SKIN.has(skin) and SKIN[skin].has(t):
		return SKIN[skin][t]
	return FOES[t].n

# ---------- weapons ----------
var WEAPONS := {
	"spear": {"n": "Trident", "rate": 0.85, "rng": 2.0, "arc": 110.0, "dmg": 14, "d": "Sweeps the area in front of you and hits every enemy in it."},
	"anchor": {"n": "Anchor", "rate": 1.15, "rng": 2.2, "arc": 140.0, "dmg": 20, "knock": 3.0, "d": "Slow, heavy swings that knock enemies back and cancel their attacks."},
	"harpoon": {"n": "Harpoon", "rate": 0.95, "rng": 4.2, "arc": 30.0, "dmg": 16, "pull": 1.5, "d": "Long reach in a narrow line. Far hits drag enemies toward you."},
}

# ---------- skills (actives, picked once) and their supports (up to V) ----------
var SKILLS := {
	"blade": {"n": "Coral blades", "d": "Coral blades circle you and cut every enemy they touch.", "icon": "blade"},
	"dart": {"n": "Spine darts", "d": "You fire spines that chase the nearest enemy.", "icon": "dart"},
	"pulse": {"n": "Tide pulse", "d": "A ring of water bursts out and hits every enemy close by.", "icon": "pulse"},
	"zap": {"n": "Static zap", "d": "Lightning jumps between enemies.", "icon": "zap"},
	"shove": {"n": "Tidal shove", "d": "When enemies crowd you or wind up next to you, you shove them back and cancel their attack.", "icon": "shove"},
	"bomb": {"n": "Ink bombs", "d": "You throw ink at the biggest group near you. It hits hard and cancels their attacks.", "icon": "bomb"},
}
var SUPPORTS := {
	"blade": [{"id": "bN", "n": "More blades", "d": "+1 blade."}, {"id": "bD", "n": "Razor coral", "d": "Blades deal 40% more damage."}],
	"dart": [{"id": "dN", "n": "Spine volley", "d": "+1 spine per shot."}, {"id": "dD", "n": "Venom tips", "d": "Spines deal 40% more damage."}],
	"pulse": [{"id": "pR", "n": "Wide pulse", "d": "The ring reaches farther."}, {"id": "pD", "n": "Crushing pulse", "d": "The ring deals 40% more damage."}],
	"zap": [{"id": "zN", "n": "Forked zap", "d": "Lightning jumps to 1 more enemy."}, {"id": "zD", "n": "Overcharge", "d": "Each jump deals 40% more damage."}],
	"shove": [{"id": "sR", "n": "Undertow", "d": "Shoves reach farther and push harder."}, {"id": "sD", "n": "Maelstrom", "d": "Shoves deal 40% more damage."}],
	"bomb": [{"id": "kR", "n": "Ink cloud", "d": "The blast covers a wider area."}, {"id": "kD", "n": "Heavy ink", "d": "The blast deals 40% more damage."}],
}

# ---------- relics (passives) ----------
# r: rarity 0 common 1 rare 2 epic. cap: max stacks.
var RELICS := [
	{"id": "plating", "n": "Coral plating", "r": 0, "cap": 4, "d": "+20 max health, and heal 20."},
	{"id": "spines", "n": "Urchin spines", "r": 0, "cap": 3, "d": "Enemies that hit you take 15 damage back."},
	{"id": "pool", "n": "Tide pool", "r": 0, "cap": 3, "d": "Heal 1 health every second."},
	{"id": "breath", "n": "Deep breath", "r": 0, "cap": 99, "d": "Heal to full right now."},
	{"id": "magnet", "n": "Pearl magnet", "r": 0, "cap": 2, "d": "Earn 50% more pearls, and pull orbs from farther away."},
	{"id": "flask", "n": "Spare flask", "r": 0, "cap": 3, "d": "+1 flask, and refill all flasks. You drink one by yourself at low health."},
	{"id": "pocket", "n": "Air pocket", "r": 0, "cap": 2, "d": "Heal 15 each time you reach a new floor."},
	{"id": "fins", "n": "Swift fins", "r": 0, "cap": 3, "d": "Swim 8% faster."},
	{"id": "whet", "n": "Whetstone", "r": 1, "cap": 3, "d": "Weapon damage +25%."},
	{"id": "rhythm", "n": "Tide rhythm", "r": 1, "cap": 3, "d": "Swing 12% faster."},
	{"id": "leech", "n": "Leech hook", "r": 1, "cap": 2, "d": "Every 5th kill heals 4."},
	{"id": "ward", "n": "Barnacle ward", "r": 1, "cap": 1, "d": "Block the first hit you take on each floor."},
	{"id": "static", "n": "Shock edge", "r": 1, "cap": 2, "d": "Weapon hits also zap another enemy nearby."},
	{"id": "wind", "n": "Second wind", "r": 1, "cap": 1, "d": "The first time you would fall, you get back up with half health."},
	{"id": "heart", "n": "Kraken heart", "r": 2, "cap": 1, "d": "+50 max health and heal to full."},
	{"id": "tines", "n": "Long tines", "r": 2, "cap": 1, "d": "Weapon reach +35%."},
	{"id": "eye", "n": "Abyssal eye", "r": 2, "cap": 1, "d": "Your skills recharge 25% faster."},
	{"id": "armor", "n": "Coral armor", "r": 2, "cap": 1, "d": "Take 20% less damage."},
	{"id": "charge", "n": "Depth charge", "r": 2, "cap": 1, "d": "Enemies you kill burst and damage enemies next to them."},
]
func relic(id: String) -> Dictionary:
	for r in RELICS:
		if r.id == id:
			return r
	return {}

# ---------- gear ----------
const GODDS := [55, 30, 12, 3]
const PULL1 := 100
const PULL10 := 900
const GDUP := [15, 30, 60, 120]
const RARITY := ["Common", "Rare", "Epic", "Legendary"]
const RCOL := [Color(0.82, 0.89, 0.9), Color(0.44, 0.82, 1.0), Color(1.0, 0.54, 0.85), Color(1.0, 0.82, 0.29)]
var GEAR := [
	{"id": "h_brass", "s": "helm", "n": "Brass helmet", "r": 0, "start": true},
	{"id": "h_copper", "s": "helm", "n": "Copper helmet", "r": 0, "hp": 10},
	{"id": "h_steel", "s": "helm", "n": "Steel helmet", "r": 1, "hp": 20},
	{"id": "h_coral", "s": "helm", "n": "Coral crest", "r": 1, "hp": 10, "spd": 0.05},
	{"id": "h_abyss", "s": "helm", "n": "Abyss helm", "r": 2, "hp": 20, "th": 10},
	{"id": "h_crown", "s": "helm", "n": "Kraken crown", "r": 3, "hp": 30, "atk": 0.15},
	{"id": "b_canvas", "s": "body", "n": "Canvas suit", "r": 0, "start": true},
	{"id": "b_patch", "s": "body", "n": "Patched suit", "r": 0, "hp": 10},
	{"id": "b_shark", "s": "body", "n": "Sharkskin suit", "r": 1, "th": 10},
	{"id": "b_kelp", "s": "body", "n": "Kelp weave", "r": 1, "hp": 10, "spd": 0.05},
	{"id": "b_plate", "s": "body", "n": "Iron plate suit", "r": 2, "hp": 25},
	{"id": "b_urchin", "s": "body", "n": "Urchin mail", "r": 2, "th": 20},
	{"id": "b_warden", "s": "body", "n": "Tidewarden mail", "r": 3, "hp": 25, "th": 10, "ward": true},
	{"id": "w_trident", "s": "weap", "k": "spear", "n": "Old trident", "r": 0, "start": true},
	{"id": "w_anchor", "s": "weap", "k": "anchor", "n": "Ship anchor", "r": 0, "boss": "king"},
	{"id": "w_harpoon", "s": "weap", "k": "harpoon", "n": "Harpoon", "r": 0, "boss": "storm"},
	{"id": "w_sharp", "s": "weap", "k": "spear", "n": "Sharp trident", "r": 0, "hp": 10},
	{"id": "w_coral", "s": "weap", "k": "spear", "n": "Coral trident", "r": 1, "atk": 0.15},
	{"id": "w_iron", "s": "weap", "k": "anchor", "n": "Iron anchor", "r": 1, "atk": 0.15},
	{"id": "w_bone", "s": "weap", "k": "harpoon", "n": "Bone harpoon", "r": 1, "hp": 10},
	{"id": "w_gild", "s": "weap", "k": "harpoon", "n": "Gilded harpoon", "r": 2, "atk": 0.15, "hp": 10},
	{"id": "w_abyss", "s": "weap", "k": "anchor", "n": "Abyss anchor", "r": 2, "atk": 0.15, "hp": 10},
	{"id": "w_storm", "s": "weap", "k": "spear", "n": "Storm trident", "r": 3, "atk": 0.3},
	{"id": "f_rubber", "s": "fins", "n": "Rubber fins", "r": 0, "start": true},
	{"id": "f_swift", "s": "fins", "n": "Swift fins", "r": 0, "spd": 0.08},
	{"id": "f_reef", "s": "fins", "n": "Reef fins", "r": 1, "spd": 0.15},
	{"id": "f_jet", "s": "fins", "n": "Jet fins", "r": 1, "cdr": 0.15},
	{"id": "f_manta", "s": "fins", "n": "Manta fins", "r": 2, "spd": 0.15, "cdr": 0.15},
	{"id": "f_levi", "s": "fins", "n": "Leviathan fins", "r": 3, "spd": 0.25, "cdr": 0.25},
]
const SLOTS := [["helm", "Helmet"], ["body", "Suit"], ["weap", "Weapon"], ["fins", "Fins"]]
func gear(id: String) -> Dictionary:
	for g in GEAR:
		if g.id == id:
			return g
	return {}
func gear_text(g: Dictionary) -> String:
	var t := []
	if g.has("k"): t.append(WEAPONS[g.k].n)
	if g.get("hp", 0): t.append("+%d max health" % g.hp)
	if g.get("atk", 0): t.append("+%d%% damage" % int(g.atk * 100))
	if g.get("spd", 0): t.append("+%d%% swim speed" % int(g.spd * 100))
	if g.get("cdr", 0): t.append("skills recharge %d%% faster" % int(g.cdr * 100))
	if g.get("th", 0): t.append("enemies that hit you take %d back" % g.th)
	if g.get("ward", false): t.append("blocks the first hit on each floor")
	return ". ".join(t) + "." if t.size() else "Basic gear."

# ---------- shrine upgrades ----------
var UPGRADES := [
	{"id": "vit", "n": "Thick hide", "d": "+15 starting health.", "cost": [30, 70, 140, 260]},
	{"id": "flask", "n": "Flask belt", "d": "+1 starting flask.", "cost": [40, 110]},
	{"id": "might", "n": "Sharpened tines", "d": "+8% weapon damage.", "cost": [50, 120, 240]},
	{"id": "relic", "n": "Heirloom", "d": "Start each level with a random common relic.", "cost": [80]},
	{"id": "luck", "n": "Lucky currents", "d": "Rare and epic relics show up more often.", "cost": [60, 160]},
	{"id": "keen", "n": "Keen eye", "d": "Choose from 4 options instead of 3 on level up.", "cost": [150]},
]

# ---------- feats ----------
var FEATS := [
	{"id": "b_king", "n": "Crown cracker", "d": "Defeat the Crab King.", "p": 15},
	{"id": "b_storm", "n": "Calm the storm", "d": "Defeat the Storm Mother.", "p": 25},
	{"id": "b_maw", "n": "Quiet deep", "d": "Defeat the Drowned Maw.", "p": 40},
	{"id": "b_kraken", "n": "Ink and iron", "d": "Defeat the Abyssal Kraken.", "p": 50},
	{"id": "b_forge", "n": "Cooled down", "d": "Defeat the Cinder Colossus.", "p": 50},
	{"id": "gold", "n": "Finders keepers", "d": "Catch a treasure crab.", "p": 15},
	{"id": "lv1", "n": "Out of the shallows", "d": "Clear The Shallows.", "p": 20},
	{"id": "lv5", "n": "Ocean floor", "d": "Clear Thermal Deep.", "p": 60},
	{"id": "lv9", "n": "Fireproof", "d": "Clear Cooling Crust.", "p": 90},
	{"id": "lv13", "n": "Wild at heart", "d": "Clear Dry Steppe.", "p": 120},
	{"id": "lv16", "n": "Glass walker", "d": "Clear Glass Desert.", "p": 200},
	{"id": "k500", "n": "Seasoned", "d": "Defeat 500 enemies in total.", "p": 30},
	{"id": "k5000", "n": "Tide of blades", "d": "Defeat 5000 enemies in total.", "p": 120},
	{"id": "lvl20", "n": "Deep learner", "d": "Reach level 20 in one dive.", "p": 30},
	{"id": "skills6", "n": "Full kit", "d": "Own all 6 skills in one dive.", "p": 40},
	{"id": "max5", "n": "Mastery", "d": "Raise a support skill to V.", "p": 20},
	{"id": "clean", "n": "Untouched", "d": "Clear a floor without taking damage.", "p": 15},
	{"id": "relic8", "n": "Collector", "d": "Hold 8 relics at once.", "p": 20},
	{"id": "rich", "n": "Pearl diver", "d": "Hold 1000 pearls at once.", "p": 30},
	{"id": "gear_leg", "n": "Legend", "d": "Pull a legendary piece of gear.", "p": 50},
	{"id": "codex", "n": "Naturalist", "d": "Meet every creature in the codex.", "p": 50},
]
