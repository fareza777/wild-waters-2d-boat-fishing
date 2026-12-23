"""
Generates data-driven JSON databases for Wild Waters: 2D Boat Fishing:
- data/fish_database.json (96 real-world freshwater, brackish, coastal, pelagic & deep-water species)
- data/biomes.json (4 expansive unlockable biomes)
- data/gear_database.json (Rods, Reels, Lines, Lures, Sonar, Boats, Traps)
- data/achievements.json (18 milestone achievements)
- data/daily_rewards.json (7-day login reward calendar)

Strictly grounded in real marine/freshwater biology. Zero magic, occultism, or mythical deities.
"""
import json
import os

DATA_DIR = os.path.join("c:\\Wild Fishing", "data")
os.makedirs(DATA_DIR, exist_ok=True)

# 12 visual archetypes matching our 4x3 hand-painted gouache sprite sheet:
# 0: trout, 1: bass, 2: catfish, 3: carp, 4: pike, 5: snapper,
# 6: flatfish, 7: eel, 8: tuna, 9: angelfish, 10: mahi, 11: grouper

BIOMES = [
    {
        "id": "emerald_river",
        "name": "Emerald River & Creek",
        "subtitle": "Freshwater • Gentle Current",
        "water_type": "Freshwater",
        "unlock_cost": 0,
        "world_width": 4400,
        "max_depth_m": 18.0,
        "ambience": "res://assets/audio/ambience/amb_river.wav",
        "bg_texture": "res://assets/art/biomes/biome_river.png",
        "sky_tint": "#D8F0EA",
        "water_top": "#2D9B8B",
        "water_deep": "#0E3B3E",
        "seabed_color": "#4F6B4E",
        "hotspot_count": 4,
        "description": "A crystal-clear mountain river winding beneath mossy timber bridges and weeping willows. Gentle currents carry nutrient-rich waters that support vibrant trout, river perch, and bottom-dwelling catfish."
    },
    {
        "id": "misty_lake",
        "name": "Misty Pine Lake",
        "subtitle": "Alpine Freshwater • Deep Shelves",
        "water_type": "Alpine Freshwater",
        "unlock_cost": 850,
        "world_width": 5200,
        "max_depth_m": 28.0,
        "ambience": "res://assets/audio/ambience/amb_lake.wav",
        "bg_texture": "res://assets/art/biomes/biome_lake.png",
        "sky_tint": "#CFE4F0",
        "water_top": "#27798E",
        "water_deep": "#0B2538",
        "seabed_color": "#495866",
        "hotspot_count": 5,
        "description": "A broad glacial lake ringed by towering conifers and cool morning mist. Submerged granite ledges and sunken cedar logs shelter prized pike, lake trout, and ancient freshwater sturgeon."
    },
    {
        "id": "mangrove_estuary",
        "name": "Mangrove Estuary",
        "subtitle": "Brackish Tidal Channels",
        "water_type": "Brackish",
        "unlock_cost": 2600,
        "world_width": 5600,
        "max_depth_m": 24.0,
        "ambience": "res://assets/audio/ambience/amb_river.wav",
        "bg_texture": "res://assets/art/biomes/biome_mangrove.png",
        "sky_tint": "#E8E8CE",
        "water_top": "#3E8C73",
        "water_deep": "#15362E",
        "seabed_color": "#5C543E",
        "hotspot_count": 5,
        "description": "Where freshwater rivers meet warm ocean tides amid tangled mangrove root labyrinths. These nutrient-dense brackish channels serve as nurseries for barramundi, snook, mangrove jacks, and mud crabs."
    },
    {
        "id": "coral_coast",
        "name": "Tropical Coral Coast",
        "subtitle": "Turquoise Lagoon & Deep Drop-Off",
        "water_type": "Marine & Pelagic",
        "unlock_cost": 6500,
        "world_width": 6400,
        "max_depth_m": 42.0,
        "ambience": "res://assets/audio/ambience/amb_ocean.wav",
        "bg_texture": "res://assets/art/biomes/biome_coral.png",
        "sky_tint": "#D4F2FF",
        "water_top": "#1BA8B8",
        "water_deep": "#072146",
        "seabed_color": "#9B8A68",
        "hotspot_count": 6,
        "description": "Sun-drenched turquoise lagoons teeming with reef fish that plunge abruptly into a cobalt pelagic drop-off. Cast along vibrant coral heads or sink deep jigs for tuna, mahi-mahi, and giant grouper."
    }
]

# Helper to build rich, realistic species entries cleanly
# Tuple format:
# (id, name, sci, biome, archetype, tint_hex, rarity, depth_zone, min_kg, max_kg, min_cm, max_cm,
#  base_val, power, behavior, best_lure, times, weathers, fact)
RAW_SPECIES = [
    # ==================== BIOME 1: EMERALD RIVER & CREEK (24 species) ====================
    ("rainbow_trout", "Rainbow Trout", "Oncorhynchus mykiss", "emerald_river", 0, "#FFFFFF", "Common", "Shallow", 0.4, 4.8, 25, 72, 24, 1.0, "acrobatic_leaper", "spinner_spoon", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast", "Mist"],
     "Recognizable by the rosy iridescent stripe along its flanks and fine black spotting. Rainbow trout thrive in cool, well-oxygenated river riffles where they feed on drifting insects and small crustaceans."),
    ("brown_trout", "Brown Trout", "Salmo trutta", "emerald_river", 0, "#E8CE9C", "Common", "Mid", 0.5, 6.2, 28, 78, 30, 1.15, "steady_pull", "spinner_spoon", ["Morning", "Dusk", "Night"], ["Overcast", "Rain", "Mist"],
     "An alert, golden-brown salmonid adorned with dark and crimson spots ringed in pale halos. Older river browns often hold under undercut banks and sunken roots waiting to ambush passing prey."),
    ("brook_trout", "Brook Trout", "Salvelinus fontinalis", "emerald_river", 0, "#B8E3B5", "Common", "Shallow", 0.25, 2.4, 20, 52, 22, 0.9, "surface_dasher", "earthworm", ["Morning", "Noon"], ["Clear", "Mist"],
     "Actually a member of the char family, the brook trout displays intricate worm-like markings across its olive back and crisp white edges along its lower fins. It requires pristine, cold spring-fed streams."),
    ("cutthroat_trout", "Cutthroat Trout", "Oncorhynchus clarkii", "emerald_river", 0, "#FFD9A6", "Uncommon", "Shallow", 0.4, 3.8, 24, 65, 38, 1.1, "acrobatic_leaper", "spinner_spoon", ["Morning", "Dusk"], ["Clear", "Overcast"],
     "Named for the vivid red-orange slashes tucked beneath its lower jaw. Native to cold mountain watersheds, cutthroat trout eagerly rise to surface ripples when aquatic insects hatch."),
    ("smallmouth_bass", "Smallmouth Bass", "Micropterus dolomieu", "emerald_river", 1, "#D6C58B", "Common", "Mid", 0.5, 4.1, 24, 58, 28, 1.25, "acrobatic_leaper", "crankbait", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "A bronze-backed freshwater predator renowned for vigorous leaps and stubborn runs in flowing water. Smallmouth bass prefer rocky gravel shoals and clear creek currents over muddy bottoms."),
    ("largemouth_bass", "Largemouth Bass", "Micropterus salmoides", "emerald_river", 1, "#FFFFFF", "Common", "Shallow", 0.6, 7.5, 28, 72, 34, 1.3, "surface_dasher", "topwater_popper", ["Morning", "Dusk"], ["Clear", "Overcast", "Rain"],
     "Sporting a dark horizontal lateral band and a jaw extending past its eye, the largemouth bass ambushes prey from submerged timber and overhanging bank reeds with explosive surface strikes."),
    ("river_chub", "River Chub", "Nocomis micropogon", "emerald_river", 3, "#D9CBB4", "Common", "Shallow", 0.15, 0.9, 14, 32, 14, 0.65, "steady_pull", "bread_dough", ["Morning", "Noon"], ["Clear", "Overcast"],
     "A hardy native minnow found in gravelly runs and gentle eddies. Male river chubs carry thousands of small pebbles in their mouths during spring to build protective spawning nests."),
    ("yellow_perch", "Yellow Perch", "Perca flavescens", "emerald_river", 1, "#F7E277", "Common", "Shallow", 0.2, 1.6, 16, 38, 18, 0.75, "steady_pull", "earthworm", ["Morning", "Noon"], ["Clear", "Overcast"],
     "Easily spotted by its golden flanks crossed with six to eight dark vertical bars and bright amber lower fins. Yellow perch travel in lively daytime schools along weed edges."),
    ("bluegill", "Bluegill Sunfish", "Lepomis macrochirus", "emerald_river", 5, "#8EC4E6", "Common", "Shallow", 0.15, 1.3, 14, 34, 15, 0.7, "surface_dasher", "earthworm", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "A deep-bodied freshwater sunfish displaying a dark blue-black ear flap and subtle turquoise sheen along the cheeks. Bluegills cruise calm coves and bridge pilings in warm daylight."),
    ("pumpkinseed", "Pumpkinseed Sunfish", "Lepomis gibbosus", "emerald_river", 5, "#F2B66D", "Common", "Shallow", 0.15, 1.0, 12, 30, 17, 0.72, "surface_dasher", "bread_dough", ["Morning", "Noon"], ["Clear"],
     "One of North America's most vividly patterned freshwater fish, dotted with orange, emerald, and sky-blue wavy streaks. It specializes in crushing tiny snails along sunlit creek margins."),
    ("channel_catfish", "Channel Catfish", "Ictalurus punctatus", "emerald_river", 2, "#FFFFFF", "Common", "Deep", 1.2, 14.5, 38, 105, 42, 1.45, "deep_diver", "earthworm", ["Dusk", "Night"], ["Overcast", "Rain", "Clear"],
     "Equipped with eight sensitive barbels covered in chemoreceptors, the channel catfish navigates murky bends effortlessly at dusk and night in search of bottom-dwelling invertebrates."),
    ("bullhead_catfish", "Brown Bullhead", "Ameiurus nebulosus", "emerald_river", 2, "#C2A17E", "Common", "Deep", 0.4, 2.8, 22, 48, 23, 0.95, "deep_diver", "earthworm", ["Dusk", "Night"], ["Overcast", "Rain"],
     "A stocky, square-tailed catfish that thrives in slow-moving river pools and soft-bottomed backwaters. It relies heavily on scent and touch rather than sight to forage after sunset."),
    ("common_carp", "Common Carp", "Cyprinus carpio", "emerald_river", 3, "#FFFFFF", "Common", "Mid", 1.5, 18.0, 40, 102, 46, 1.55, "heavy_thrasher", "bread_dough", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast", "Rain"],
     "A powerful, golden-scaled bottom forager with two pairs of short mouth barbels. Common carp root gently through river silt and put up long, surging runs once hooked."),
    ("mirror_carp", "Mirror Carp", "Cyprinus carpio specularis", "emerald_river", 3, "#F5D08A", "Uncommon", "Mid", 2.0, 21.0, 44, 108, 62, 1.65, "heavy_thrasher", "bread_dough", ["Morning", "Dusk"], ["Overcast", "Mist"],
     "A naturally occurring genetic scale variant of the common carp displaying oversized, gleaming patches of scales along smooth leather-like flanks. Highly prized by patient freshwater anglers."),
    ("river_grayling", "Arctic Grayling", "Thymallus arcticus", "emerald_river", 0, "#B8D4F5", "Uncommon", "Shallow", 0.3, 2.2, 24, 54, 48, 1.05, "acrobatic_leaper", "spinner_spoon", ["Morning", "Noon"], ["Clear", "Mist"],
     "Distinguished by a magnificent sail-like dorsal fin flecked with iridescent violet and turquoise spots. Grayling inhabit sparkling, gravel-bottomed streams with brisk currents."),
    ("european_chub", "European Chub", "Squalius cephalus", "emerald_river", 3, "#C8D1BA", "Common", "Mid", 0.6, 4.2, 28, 64, 29, 1.0, "steady_pull", "bread_dough", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "A streamlined cyprinid with large dark-edged scales and rosy anal fins. Cautious by nature, chub cruise shaded bends under overhanging willow branches watching for fallen beetles."),
    ("river_barbel", "River Barbel", "Barbus barbus", "emerald_river", 3, "#D9C38C", "Uncommon", "Deep", 1.0, 8.5, 36, 86, 56, 1.6, "deep_diver", "earthworm", ["Morning", "Dusk", "Night"], ["Overcast", "Rain"],
     "Built like a living torpedo with a flattened belly and four fleshy barbels to hug fast riverbeds. Barbel are celebrated for relentless deep-water power in brisk currents."),
    ("american_eel", "American Eel", "Anguilla rostrata", "emerald_river", 7, "#FFFFFF", "Uncommon", "Deep", 0.5, 4.5, 45, 118, 52, 1.35, "deep_diver", "earthworm", ["Dusk", "Night"], ["Rain", "Overcast", "Mist"],
     "A catadromous traveler born in the distant Sargasso Sea that migrates thousands of kilometers up freshwater rivers to mature. It slips quietly among sunken river stones after dark."),
    ("white_sucker", "White Sucker", "Catostomus commersonii", "emerald_river", 3, "#D4D9CC", "Common", "Deep", 0.4, 3.0, 26, 56, 20, 0.85, "steady_pull", "earthworm", ["Morning", "Dusk"], ["Overcast", "Clear"],
     "A slender bottom-feeder with a downward-facing mouth designed for grazing algae and aquatic larvae from submerged cobbles. It plays an essential role in healthy river food webs."),
    ("rock_bass", "Rock Bass", "Ambloplites rupestris", "emerald_river", 1, "#C2AE88", "Common", "Mid", 0.2, 1.4, 15, 33, 21, 0.8, "steady_pull", "crankbait", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "Recognized by its glowing ruby-red iris and mottled olive-bronze scales. Rock bass shelter beside submerged bridge abutments and limestone ledges in clear streams."),
    ("freshwater_drum", "Freshwater Drum", "Aplodinotus grunniens", "emerald_river", 5, "#CBD4DC", "Uncommon", "Deep", 1.2, 12.0, 35, 88, 54, 1.5, "heavy_thrasher", "crankbait", ["Noon", "Dusk", "Night"], ["Overcast", "Rain"],
     "The only strictly freshwater member of the croaker family, capable of producing a low resonant drumming sound by vibrating specialized muscles against its swim bladder."),
    ("golden_trout", "Golden Trout", "Oncorhynchus aguabonita", "emerald_river", 0, "#FFD25E", "Rare", "Mid", 0.3, 2.6, 22, 56, 115, 1.35, "acrobatic_leaper", "spinner_spoon", ["Morning", "Dusk"], ["Clear", "Mist"],
     "Native to high-elevation clear streams, this radiant trout gleams with sunlit amber sides, scarlet belly bands, and bold dark oval parr marks that persist into adulthood."),
    ("flathead_catfish", "Flathead Catfish", "Pylodictis olivaris", "emerald_river", 2, "#C49E66", "Rare", "Deep", 3.5, 28.0, 55, 132, 145, 1.95, "heavy_thrasher", "crankbait", ["Dusk", "Night"], ["Rain", "Overcast"],
     "A solitary ambush giant with a broad, flattened head and mottled olive-gold camouflage. Flatheads rest in deep logjams by day and patrol river channels under cover of darkness."),
    ("atlantic_salmon", "Atlantic Salmon", "Salmo salar", "emerald_river", 0, "#C7E2F2", "Legendary", "Mid", 3.0, 22.0, 62, 128, 220, 2.2, "acrobatic_leaper", "spinner_spoon", ["Morning", "Dusk"], ["Rain", "Mist", "Overcast"],
     "A silver-flanked migratory marvel that journeys from open ocean feeding grounds back to its natal freshwater river. Celebrated for breathtaking aerial leaps and tireless upstream runs."),

    # ==================== BIOME 2: MISTY PINE LAKE (24 species) ====================
    ("lake_trout", "Lake Trout", "Salvelinus namaycush", "misty_lake", 0, "#9EB8C4", "Common", "Deep", 1.5, 16.0, 44, 108, 68, 1.65, "deep_diver", "deep_jig", ["Morning", "Noon", "Dusk"], ["Mist", "Overcast", "Clear"],
     "A cold-water char inhabiting the deepest oxygenated basins of glacial pine lakes. Marked with pale cream spots across slate-green flanks, lake trout can live for several decades."),
    ("northern_pike", "Northern Pike", "Esox lucius", "misty_lake", 4, "#FFFFFF", "Common", "Mid", 1.8, 17.5, 52, 125, 76, 1.8, "surface_dasher", "crankbait", ["Morning", "Noon", "Dusk"], ["Overcast", "Mist", "Clear"],
     "An elongated ambush hunter with a duck-bill snout and bean-shaped pale markings across emerald sides. Pike burst from submerged weed beds at astonishing acceleration."),
    ("walleye", "Walleye", "Sander vitreus", "misty_lake", 4, "#E6D28C", "Common", "Deep", 0.8, 7.2, 34, 82, 62, 1.45, "deep_diver", "crankbait", ["Dusk", "Night", "Morning"], ["Overcast", "Mist", "Rain"],
     "Named for its pearlescent light-gathering tapetum lucidum eye layer, which gives the walleye superior vision in dim twilight and misty lake waters while hunting along rocky drop-offs."),
    ("black_crappie", "Black Crappie", "Pomoxis nigromaculatus", "misty_lake", 5, "#B7C9C4", "Common", "Shallow", 0.25, 1.9, 18, 42, 40, 1.0, "steady_pull", "spinner_spoon", ["Morning", "Dusk"], ["Clear", "Mist"],
     "A silvery-green panfish speckled with irregular charcoal blotches. Black crappie gather near fallen lakeside pine branches and suspended brush piles during calm mornings."),
    ("white_crappie", "White Crappie", "Pomoxis annularis", "misty_lake", 5, "#D9E4E0", "Common", "Shallow", 0.25, 1.8, 18, 40, 38, 0.95, "steady_pull", "earthworm", ["Morning", "Noon"], ["Clear", "Overcast"],
     "Slightly more streamlined than its darker cousin, the white crappie shows faint vertical bars along translucent silver sides and favors open misty coves."),
    ("lake_whitefish", "Lake Whitefish", "Coregonus clupeaformis", "misty_lake", 0, "#DCE8F0", "Common", "Deep", 0.8, 5.4, 34, 68, 52, 1.3, "deep_diver", "deep_jig", ["Morning", "Noon"], ["Mist", "Clear"],
     "A bright silver salmonid with an adipose fin and forked tail that cruises deep rocky lake basins feeding on freshwater shrimp and benthic mollusks."),
    ("kokanee_salmon", "Kokanee Salmon", "Oncorhynchus nerka", "misty_lake", 0, "#E8A6A6", "Uncommon", "Mid", 0.4, 2.5, 25, 52, 74, 1.4, "acrobatic_leaper", "spinner_spoon", ["Morning", "Dusk"], ["Clear", "Mist"],
     "A landlocked form of sockeye salmon that spends its entire life cycle in cold alpine lakes. Feeding primarily on pelagic zooplankton, kokanee roam mid-water thermoclines in shimmering schools."),
    ("yellow_bullhead", "Yellow Bullhead", "Ameiurus natalis", "misty_lake", 2, "#E3CC78", "Common", "Deep", 0.4, 2.4, 22, 46, 44, 1.1, "deep_diver", "earthworm", ["Dusk", "Night"], ["Rain", "Overcast"],
     "Distinguished from other bullheads by its bright white chin barbels and warm olive-yellow sides. It explores calm vegetated lake bays under night skies."),
    ("burbot", "Alpine Burbot", "Lota lota", "misty_lake", 7, "#B59C72", "Uncommon", "Deep", 1.0, 9.5, 40, 94, 88, 1.65, "deep_diver", "deep_jig", ["Dusk", "Night"], ["Mist", "Rain", "Overcast"],
     "The world's only strictly freshwater member of the cod family, sporting a single chin barbel and mottled amber-brown camouflage. Burbot thrive in chilly lake depths."),
    ("chain_pickerel", "Chain Pickerel", "Esox niger", "misty_lake", 4, "#C5D99A", "Common", "Shallow", 0.6, 3.6, 36, 72, 48, 1.3, "surface_dasher", "topwater_popper", ["Morning", "Noon"], ["Clear", "Overcast"],
     "Bearing an intricate dark chain-link pattern over olive-green flanks and a bold dark teardrop beneath its eye, this agile ambush fish darts out of lily pads and submerged timber."),
    ("european_perch", "Alpine Perch", "Perca fluviatilis", "misty_lake", 1, "#D9E089", "Common", "Shallow", 0.3, 2.6, 18, 48, 46, 1.15, "steady_pull", "spinner_spoon", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "A bold striped predator with fiery vermilion-orange pelvic and tail fins. Larger perch leave the school to stalk minnows along rocky lakeside ledges."),
    ("tench", "Emerald Tench", "Tinca tinca", "misty_lake", 3, "#8AB37D", "Uncommon", "Mid", 0.8, 5.2, 28, 62, 72, 1.45, "steady_pull", "bread_dough", ["Morning", "Dusk"], ["Mist", "Overcast"],
     "Clad in tiny olive-emerald scales with a silky sheen and distinctive crimson-orange eyes. Tench announce their presence in quiet bays by sending fine strings of bubbles to the surface."),
    ("common_bream", "Lake Bream", "Abramis brama", "misty_lake", 5, "#B8B09C", "Common", "Mid", 0.7, 5.8, 30, 68, 45, 1.1, "steady_pull", "bread_dough", ["Morning", "Dusk"], ["Overcast", "Mist"],
     "A deep-bodied bronze-silver cyprinid that grazes in peaceful shoals over soft lake beds. Its protrusible mouth acts like a gentle vacuum for aquatic larvae."),
    ("zander", "Zander", "Sander lucioperca", "misty_lake", 4, "#BFCAD1", "Uncommon", "Deep", 1.5, 12.5, 45, 102, 96, 1.85, "deep_diver", "crankbait", ["Dusk", "Night"], ["Overcast", "Rain", "Mist"],
     "A sleek Eurasian cousin of the walleye featuring translucent glassy eyes and razor-sharp canine teeth. Zander patrol deep rocky drop-offs in low light."),
    ("muskellunge", "Muskellunge", "Esox masquinongy", "misty_lake", 4, "#B5C49E", "Rare", "Mid", 4.5, 26.0, 76, 142, 195, 2.35, "heavy_thrasher", "topwater_popper", ["Morning", "Dusk"], ["Overcast", "Rain", "Mist"],
     "Known as the fish of ten thousand casts, the muskellunge is the largest apex predator of northern pine lakes. It often follows lures right to the boat hull before striking."),
    ("arctic_char", "Arctic Char", "Salvelinus alpinus", "misty_lake", 0, "#F0A88A", "Rare", "Deep", 1.2, 9.8, 38, 86, 165, 1.9, "acrobatic_leaper", "deep_jig", ["Morning", "Dusk"], ["Mist", "Clear"],
     "Among the northernmost freshwater fishes on Earth, glowing with sunset-coral bellies and pale pink spotting along steel-blue backs in icy glacial depths."),
    ("bowfin", "Bowfin", "Amia calva", "misty_lake", 7, "#9DB087", "Uncommon", "Shallow", 1.2, 7.8, 45, 88, 84, 1.7, "heavy_thrasher", "topwater_popper", ["Noon", "Dusk", "Night"], ["Overcast", "Rain"],
     "A living relic whose lineage dates back to the Jurassic era, identifiable by its undulating ribbon-like dorsal fin and dark spot near the tail base. It can gulp surface air when oxygen dips."),
    ("longnose_gar", "Longnose Gar", "Lepisosteus osseus", "misty_lake", 4, "#CFC9A3", "Uncommon", "Shallow", 1.8, 14.0, 65, 148, 92, 1.75, "surface_dasher", "topwater_popper", ["Noon", "Dusk"], ["Clear", "Overcast"],
     "Armored in interlocking diamond-shaped ganoid scales and armed with a slender needle-toothed beak. Longnose gar bask lazily just beneath calm sunlit lake surfaces."),
    ("silver_carp", "Silver Carp", "Hypophthalmichthys molitrix", "misty_lake", 3, "#DCE3E8", "Common", "Shallow", 1.5, 15.0, 42, 98, 56, 1.5, "acrobatic_leaper", "bread_dough", ["Morning", "Noon"], ["Clear", "Overcast"],
     "A bright silver filter-feeding carp that cruises upper lake columns straining microscopic plankton. Easily startled by boat wakes, it can leap high above the water."),
    ("koi_carp", "Nishikigoi Carp", "Cyprinus rubrofuscus", "misty_lake", 3, "#FFB37A", "Rare", "Shallow", 1.2, 11.5, 36, 88, 175, 1.6, "steady_pull", "bread_dough", ["Morning", "Noon", "Dusk"], ["Clear", "Mist"],
     "An ornamental domesticated carp showcasing vivid calico patterns of vermilion, ivory, and deep ink. Thriving in tranquil alpine coves, every specimen bears unique natural brushwork."),
    ("splake", "Splake Trout", "Salvelinus fontinalis x namaycush", "misty_lake", 0, "#B8D6C7", "Uncommon", "Mid", 0.8, 6.4, 32, 74, 82, 1.55, "acrobatic_leaper", "spinner_spoon", ["Morning", "Dusk"], ["Mist", "Overcast"],
     "A vigorous natural-biology hybrid of brook trout and lake trout combining rapid growth with deep-water cold tolerance and bright speckled flanks."),
    ("white_bass", "White Bass", "Morone chrysops", "misty_lake", 1, "#D8E4ED", "Common", "Shallow", 0.4, 2.4, 22, 44, 42, 1.15, "surface_dasher", "spinner_spoon", ["Morning", "Dusk"], ["Clear", "Overcast"],
     "A sleek silvery temperate bass lined with neat charcoal stripes. White bass chase shad schools into boiling surface frenzies beneath circling lake birds."),
    ("freshwater_eel_lake", "European Lake Eel", "Anguilla anguilla", "misty_lake", 7, "#B5C29E", "Uncommon", "Deep", 0.6, 5.2, 48, 112, 80, 1.5, "deep_diver", "earthworm", ["Night", "Dusk"], ["Rain", "Mist"],
     "A secretive nocturnal navigator that shelters beneath sunken timber and glacial boulders during daylight before gliding silently across the lake floor at night."),
    ("lake_sturgeon", "Lake Sturgeon", "Acipenser fulvescens", "misty_lake", 2, "#8FA3AD", "Legendary", "Deep", 12.0, 68.0, 110, 210, 340, 2.75, "heavy_thrasher", "deep_jig", ["Morning", "Dusk", "Night"], ["Mist", "Rain", "Overcast"],
     "An ancient armored giant clad in five rows of bony scutes with four sensitive barbels trailing ahead of its mouth. Lake sturgeon can live over a century in deep freshwater basins."),

    # ==================== BIOME 3: MANGROVE ESTUARY (24 species) ====================
    ("barramundi", "Barramundi", "Lates calcarifer", "mangrove_estuary", 1, "#CFD9D6", "Common", "Mid", 1.8, 22.0, 48, 128, 118, 2.1, "acrobatic_leaper", "crankbait", ["Morning", "Dusk", "Night"], ["Overcast", "Rain", "Clear"],
     "A famed silver-scaled estuarine ambush predator with concave forehead and glowing amber eyes. Barramundi patrol shaded mangrove root tangles and explode skyward when hooked."),
    ("common_snook", "Common Snook", "Centropomus undecimalis", "mangrove_estuary", 4, "#E0DFC8", "Common", "Shallow", 1.5, 16.0, 45, 115, 112, 2.0, "surface_dasher", "topwater_popper", ["Morning", "Dusk", "Night"], ["Clear", "Overcast"],
     "Unmistakable for the razor-sharp black lateral stripe running from gill to tail across shimmering silver sides. Snook stack along tidal mangrove channels waiting for outgoing currents."),
    ("mangrove_jack", "Mangrove Red Snapper", "Lutjanus argentimaculatus", "mangrove_estuary", 5, "#E07B67", "Common", "Mid", 1.0, 9.5, 32, 84, 106, 2.05, "deep_diver", "shrimp_rig", ["Morning", "Dusk", "Night"], ["Overcast", "Rain"],
     "A bronze-crimson reef and estuary fighter notorious for ferocious initial runs straight back into gnarled mangrove roots. Juveniles mature in brackish creeks before migrating offshore."),
    ("red_drum", "Red Drum", "Sciaenops ocellatus", "mangrove_estuary", 5, "#E6A26E", "Common", "Shallow", 1.5, 20.0, 42, 118, 115, 2.1, "heavy_thrasher", "shrimp_rig", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "Burnished in warm copper-gold tones with one or more distinct black eyespots near its tail base that confuse predators. Red drum cruise shallow estuarine flats searching for crabs."),
    ("spotted_seatrout", "Spotted Seatrout", "Cynoscion nebulosus", "mangrove_estuary", 0, "#CBDCE0", "Common", "Shallow", 0.6, 5.4, 30, 74, 88, 1.55, "surface_dasher", "shrimp_rig", ["Morning", "Dusk"], ["Clear", "Mist"],
     "Despite its name, a member of the drum family adorned with crisp dark spots across its upper back and tail fin. It hunts shrimp over estuarine seagrass meadows."),
    ("archerfish", "Banded Archerfish", "Toxotes jaculatrix", "mangrove_estuary", 9, "#E3DFB8", "Uncommon", "Shallow", 0.15, 0.9, 14, 28, 128, 1.25, "surface_dasher", "topwater_popper", ["Morning", "Noon"], ["Clear", "Overcast"],
     "A remarkable brackish sharpshooter capable of compressing its gill covers to fire precise jets of water at insects perched on overhanging mangrove leaves up to two meters above."),
    ("mudskipper_giant", "Giant Mudskipper", "Periophthalmodon schlosseri", "mangrove_estuary", 7, "#9E9B72", "Uncommon", "Shallow", 0.15, 0.7, 15, 27, 118, 1.1, "surface_dasher", "earthworm", ["Morning", "Noon"], ["Clear", "Rain"],
     "An amphibious estuarine goby with high periscope eyes and muscular pectoral fins used to hop across exposed mangrove mudflats at low tide while breathing through moist skin."),
    ("estuarine_flounder", "Southern Flounder", "Paralichthys lethostigma", "mangrove_estuary", 6, "#FFFFFF", "Common", "Deep", 0.6, 5.8, 28, 68, 96, 1.5, "deep_diver", "shrimp_rig", ["Morning", "Noon", "Dusk"], ["Overcast", "Clear"],
     "A master of estuarine camouflage whose eyes both migrate to the left side of its head during development. It buries itself flush in sandy channel bottoms awaiting passing prey."),
    ("black_drum", "Black Drum", "Pogonias cromis", "mangrove_estuary", 5, "#9AA3AB", "Common", "Deep", 2.0, 28.0, 44, 125, 124, 2.2, "heavy_thrasher", "shrimp_rig", ["Noon", "Dusk", "Night"], ["Overcast", "Rain"],
     "Equipped with heavy pavement-like pharyngeal teeth capable of crushing oysters and clams effortlessly. Chin barbels help it feel for shellfish across murky estuary beds."),
    ("sheepshead", "Sheepshead Bream", "Archosargus probatocephalus", "mangrove_estuary", 5, "#C7CED1", "Common", "Mid", 0.8, 7.2, 26, 66, 94, 1.65, "deep_diver", "shrimp_rig", ["Morning", "Noon"], ["Clear", "Overcast"],
     "Boldly banded in five to six charcoal vertical stripes with blunt human-like incisor teeth specialized for nibbling barnacles right off weathered wooden dock pilings."),
    ("striped_mullet", "Striped Mullet", "Mugil cephalus", "mangrove_estuary", 0, "#CFD6DB", "Common", "Shallow", 0.4, 3.2, 25, 58, 74, 1.25, "acrobatic_leaper", "bread_dough", ["Morning", "Noon"], ["Clear"],
     "A sleek silvery coastal schooling fish known for sudden joyous leaps clear of calm estuary water. Mullet graze organic detritus and micro-algae along tidal flats."),
    ("tarpon", "Atlantic Tarpon", "Megalops atlanticus", "mangrove_estuary", 8, "#E3EEF5", "Rare", "Mid", 8.0, 65.0, 95, 215, 285, 2.9, "acrobatic_leaper", "topwater_popper", ["Morning", "Dusk", "Night"], ["Clear", "Overcast", "Mist"],
     "Armored in plate-sized mirror-silver scales and nicknamed the Silver King. Tarpon roll at the surface to gulp air into a specialized swim bladder and leap dramatically during battle."),
    ("gafftopsail_catfish", "Gafftopsail Catfish", "Bagre marinus", "mangrove_estuary", 2, "#A6BCC9", "Common", "Deep", 0.8, 4.5, 34, 68, 86, 1.55, "deep_diver", "shrimp_rig", ["Dusk", "Night"], ["Overcast", "Rain"],
     "A sleek steel-blue marine catfish recognized by the long ribbon-like filament streaming from its dorsal fin. It cruises tidal channels in loose feeding groups."),
    ("milkfish", "Milkfish", "Chanos chanos", "mangrove_estuary", 8, "#DCE9F0", "Uncommon", "Shallow", 1.5, 12.0, 48, 118, 134, 2.05, "surface_dasher", "bread_dough", ["Morning", "Noon"], ["Clear"],
     "A streamlined, deeply forked-tail coastal cruiser possessing extraordinary speed and endurance. Milkfish feed on benthic algae mats and dart cleanly through brackish channels."),
    ("threadfin_salmon", "King Threadfin", "Polydactylus macrochir", "mangrove_estuary", 0, "#E0D1B4", "Uncommon", "Mid", 1.8, 16.0, 48, 122, 148, 2.15, "steady_pull", "shrimp_rig", ["Morning", "Dusk"], ["Overcast", "Mist"],
     "Equipped with five delicate whisker-like pectoral filaments that sweep muddy tidal bottoms like fingertips to locate burrowing prawns and small crabs in zero visibility."),
    ("brackish_scat", "Spotted Scat", "Scatophagus argus", "mangrove_estuary", 9, "#D9C893", "Common", "Shallow", 0.25, 1.6, 15, 34, 82, 1.2, "steady_pull", "bread_dough", ["Morning", "Noon"], ["Clear", "Overcast"],
     "A compressed silvery-gold estuarine fish dotted with bold dark spots. Spotted scats glide around mangrove pilings grazing coastal algae and organic tidbits."),
    ("mono_fish", "Silver Moony", "Monodactylus argenteus", "mangrove_estuary", 9, "#DFEAF0", "Common", "Shallow", 0.2, 1.1, 14, 26, 78, 1.15, "surface_dasher", "shrimp_rig", ["Morning", "Noon", "Dusk"], ["Clear"],
     "Shaped like a shimmering silver diamond trimmed in pale gold fins, silver moonies weave in tight synchronized schools among dappled mangrove roots."),
    ("estuary_stingray", "Estuary Whipray", "Urogymnus polylepis", "mangrove_estuary", 6, "#B09D82", "Rare", "Deep", 5.0, 42.0, 65, 165, 245, 2.65, "heavy_thrasher", "shrimp_rig", ["Noon", "Dusk", "Night"], ["Overcast", "Rain"],
     "A broad, graceful cartilaginous ray that undulates smoothly over sandy estuarine floors, using electroreceptors around its snout to detect buried bivalves and crustaceans."),
    ("ladyfish", "Ladyfish", "Elops saurus", "mangrove_estuary", 4, "#E1EDF5", "Common", "Shallow", 0.5, 3.8, 36, 82, 85, 1.6, "acrobatic_leaper", "spinner_spoon", ["Morning", "Dusk"], ["Clear", "Overcast"],
     "A slender silver relative of the tarpon celebrated for rapid-fire tumbling leaps the instant it feels line tension. It hunts baitfish beneath circling estuary seabirds."),
    ("jack_crevalle", "Jack Crevalle", "Caranx hippos", "mangrove_estuary", 8, "#D4DC9E", "Uncommon", "Mid", 2.0, 21.0, 46, 112, 156, 2.4, "heavy_thrasher", "topwater_popper", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "A bulldog of coastal estuaries with a blunt profile, gleaming gold-silver belly, and deeply lunate tail. Packs of jack crevalle herd baitfish noisily against mangrove shorelines."),
    ("tripe_tail", "Atlantic Tripletail", "Lobotes surinamensis", "mangrove_estuary", 5, "#A8987B", "Uncommon", "Shallow", 1.2, 11.0, 34, 86, 142, 1.9, "steady_pull", "shrimp_rig", ["Noon", "Dusk"], ["Clear", "Overcast"],
     "Named for rounded dorsal and anal fins that flank its tail like three lobes. Tripletail float sideways near drifting mangrove leaves, mimicking dead foliage to ambush shrimp."),
    ("mangrove_moray", "Estuarine Moray", "Gymnothorax tile", "mangrove_estuary", 7, "#8F7C64", "Uncommon", "Deep", 0.6, 3.4, 42, 82, 136, 1.8, "deep_diver", "shrimp_rig", ["Dusk", "Night"], ["Rain", "Mist"],
     "A speckled bronze-brown moray adapted to brackish river mouths. It tucks into root crevices by day and emerges with rising twilight tides to hunt small crabs."),
    ("bull_huss_hound", "Estuary Smoothhound", "Mustelus mustelus", "mangrove_estuary", 4, "#B5BEC4", "Rare", "Deep", 3.5, 18.0, 75, 145, 230, 2.55, "steady_pull", "deep_jig", ["Dusk", "Night"], ["Overcast", "Rain"],
     "A harmless, slender coastal shark equipped with flat crushing teeth rather than sharp blades, specializing in crabs and lobsters along muddy tidal channels."),
    ("goliath_grouper_juv", "Mangrove Giant Grouper", "Epinephelus lanceolatus", "mangrove_estuary", 11, "#D6B06C", "Legendary", "Deep", 14.0, 85.0, 95, 205, 480, 3.25, "heavy_thrasher", "deep_jig", ["Morning", "Dusk", "Night"], ["Overcast", "Rain", "Mist"],
     "One of the largest bony reef-and-estuary dwellers on Earth. Young giants shelter in deep brackish channels beneath sunken docks before moving outward to coastal reefs."),

    # ==================== BIOME 4: TROPICAL CORAL COAST (24 species) ====================
    ("clown_triggerfish", "Clown Triggerfish", "Balistoides conspicillum", "coral_coast", 9, "#FFD56B", "Common", "Shallow", 0.5, 2.8, 22, 48, 162, 1.85, "steady_pull", "shrimp_rig", ["Morning", "Noon"], ["Clear"],
     "Unmistakable across sunlit coral ledges for its bold white polka dots, bright gold saddle, and crisp orange lips. It locks its first dorsal spine upright to wedge safely inside reef crevices."),
    ("emperor_angelfish", "Emperor Angelfish", "Pomacanthus imperator", "coral_coast", 9, "#FFFFFF", "Common", "Shallow", 0.4, 2.2, 20, 42, 168, 1.75, "surface_dasher", "shrimp_rig", ["Morning", "Noon"], ["Clear"],
     "Striped in electric royal blue and sunlit saffron-yellow with a sleek dark eye mask. Emperor angelfish glide majestically over coral gardens grazing reef sponges."),
    ("regal_tang", "Palette Surgeonfish", "Paracanthurus hepatus", "coral_coast", 9, "#5CA9F5", "Common", "Shallow", 0.3, 1.4, 16, 32, 154, 1.65, "surface_dasher", "bread_dough", ["Morning", "Noon"], ["Clear"],
     "Dressed in vivid cobalt blue accented by a bold black palette mark and sunny yellow tail. Surgeonfish keep coral reefs healthy by nibbling excess filamentous algae."),
    ("parrotfish", "Stoplight Parrotfish", "Sparisoma viride", "coral_coast", 5, "#5ED4B0", "Common", "Shallow", 0.8, 4.2, 26, 56, 158, 1.8, "steady_pull", "shrimp_rig", ["Morning", "Noon"], ["Clear"],
     "Armed with fused beak-like teeth that scrape algae from dead coral rock, grinding it into fine white beach sand—a single adult parrotfish produces hundreds of kilograms of sand yearly."),
    ("coral_trout", "Leopard Coral Grouper", "Plectropomus leopardus", "coral_coast", 11, "#F26E5B", "Common", "Mid", 1.5, 11.5, 38, 86, 195, 2.35, "deep_diver", "deep_jig", ["Morning", "Dusk"], ["Clear", "Overcast"],
     "A radiant coral-red reef hunter dusted from nose to tail with tiny sapphire-blue spots. Coral trout hover effortlessly along sunlit reef edges waiting to ambush darting damselfish."),
    ("red_snapper", "Northern Red Snapper", "Lutjanus campechanus", "coral_coast", 5, "#FA7B73", "Common", "Deep", 1.8, 16.5, 38, 95, 205, 2.4, "deep_diver", "deep_jig", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "Clad in luminous rosy-red scales with bright crimson irises, red snappers school around deep offshore coral ledges and submerged reef drop-offs."),
    ("yellowtail_snapper", "Yellowtail Snapper", "Ocyurus chrysurus", "coral_coast", 5, "#FFE07D", "Common", "Shallow", 0.6, 3.8, 25, 62, 165, 1.9, "surface_dasher", "shrimp_rig", ["Morning", "Noon", "Dusk"], ["Clear"],
     "Easily recognized by the vivid canary-yellow stripe sweeping from snout into its deeply forked golden tail. Yellowtail snappers cruise gracefully above vibrant outer reefs."),
    ("mahi_mahi", "Mahi-Mahi", "Coryphaena hippurus", "coral_coast", 10, "#FFFFFF", "Uncommon", "Mid", 3.5, 24.0, 68, 155, 265, 2.85, "acrobatic_leaper", "topwater_popper", ["Morning", "Noon"], ["Clear", "Overcast"],
     "An iridescent pelagic sprinter flashing electric emerald, turquoise, and gleaming gold along open blue drop-offs. Mahi-mahi grow remarkably fast and erupt in dazzling aerial leaps."),
    ("yellowfin_tuna", "Yellowfin Tuna", "Thunnus albacares", "coral_coast", 8, "#F5E27F", "Uncommon", "Deep", 8.0, 62.0, 88, 195, 330, 3.2, "deep_diver", "deep_jig", ["Morning", "Dusk"], ["Clear", "Overcast", "Rain"],
     "A warm-blooded ocean athlete boasting metallic navy backs and sweeping sickle-shaped golden dorsal and anal fins. Yellowfin tuna tear across deep blue drop-offs at blistering speeds."),
    ("bluefin_tuna", "Pacific Bluefin Tuna", "Thunnus orientalis", "coral_coast", 8, "#FFFFFF", "Rare", "Deep", 18.0, 120.0, 115, 245, 520, 3.75, "heavy_thrasher", "glow_squid", ["Morning", "Dusk", "Night"], ["Overcast", "Rain", "Clear"],
     "Engineered for open-ocean endurance with retractable fins that tuck into body grooves for minimal drag. Capable of maintaining elevated body temperatures in frigid deep currents."),
    ("great_barracuda", "Great Barracuda", "Sphyraena barracuda", "coral_coast", 4, "#C5D8E3", "Common", "Mid", 2.5, 22.0, 68, 165, 215, 2.65, "surface_dasher", "crankbait", ["Morning", "Noon", "Dusk"], ["Clear"],
     "A gleaming silver-arrow hunter hovering motionless over reef channels before launching lightning-fast strikes. Its reflective scales blend seamlessly against sunlit surface ripples."),
    ("wahoo", "Wahoo", "Acanthocybium solandri", "coral_coast", 4, "#8CBFE6", "Uncommon", "Mid", 4.5, 34.0, 85, 185, 295, 3.1, "surface_dasher", "crankbait", ["Morning", "Noon"], ["Clear", "Overcast"],
     "Striped in shimmering cobalt-blue tiger bars and ranked among the fastest swimmers in the sea, capable of bursts exceeding 70 km/h along offshore coral ledges."),
    ("king_mackerel", "King Mackerel", "Scomberomorus cavalla", "coral_coast", 8, "#B8D2E0", "Common", "Mid", 2.2, 20.0, 58, 142, 210, 2.55, "surface_dasher", "spinner_spoon", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "A sleek, iridescent silver-olive coastal migrant that slashes through baitfish schools along reef drop-offs with blistering screaming-drag runs."),
    ("giant_trevally", "Giant Trevally", "Caranx ignobilis", "coral_coast", 8, "#C7D1D6", "Rare", "Mid", 6.0, 48.0, 74, 158, 395, 3.45, "heavy_thrasher", "topwater_popper", ["Morning", "Dusk"], ["Clear", "Overcast", "Rain"],
     "The undisputed heavyweight brawler of tropical coral drop-offs. Broad-shouldered and relentlessly muscular, giant trevally crush surface poppers in dramatic white-water explosions."),
    ("cobia", "Cobia", "Rachycentron canadum", "coral_coast", 4, "#B5A58E", "Uncommon", "Mid", 4.0, 32.0, 75, 168, 275, 2.85, "steady_pull", "deep_jig", ["Morning", "Noon"], ["Clear", "Overcast"],
     "A curious dark-chocolate coastal traveler with a broad flattened head and crisp pale flank stripe. Cobia frequently shadow drifting buoys and coral ledges."),
    ("peacock_flounder", "Peacock Flounder", "Bothus lunatus", "coral_coast", 6, "#8AC9E6", "Common", "Deep", 0.5, 3.0, 24, 48, 172, 1.75, "deep_diver", "shrimp_rig", ["Noon", "Dusk"], ["Clear"],
     "A dazzling tropical flatfish covered in electric sky-blue rings that can shift its color pattern in mere seconds to match surrounding coral rubble and bright lagoon sand."),
    ("green_moray", "Green Moray Eel", "Gymnothorax funebris", "coral_coast", 7, "#90C96D", "Uncommon", "Deep", 2.5, 16.0, 78, 175, 240, 2.55, "deep_diver", "glow_squid", ["Dusk", "Night"], ["Clear", "Overcast"],
     "Actually brown-skinned beneath a protective golden-yellow mucus coat that gives it a lush emerald hue. Green morays glide smoothly among reef caverns after sunset."),
    ("red_grouper", "Red Reef Grouper", "Epinephelus morio", "coral_coast", 11, "#FFFFFF", "Common", "Deep", 2.0, 18.0, 44, 102, 225, 2.5, "deep_diver", "deep_jig", ["Morning", "Dusk", "Night"], ["Overcast", "Clear"],
     "A robust reddish-brown reef dweller known as an ecosystem engineer—it sweeps sand away from limestone crevices with its fins, creating thriving micro-habitats for tiny reef creatures."),
    ("napoleon_wrasse", "Humphead Wrasse", "Cheilinus undulatus", "coral_coast", 11, "#5ED1C7", "Rare", "Mid", 8.0, 58.0, 72, 178, 445, 3.3, "heavy_thrasher", "shrimp_rig", ["Morning", "Noon"], ["Clear"],
     "An iconic turquoise-jade coral reef gentle giant adorned with intricate maze-like facial markings and a prominent forehead crest. It feeds on crown-of-thorns starfish, protecting reefs."),
    ("manta_eagle_ray", "Spotted Eagle Ray", "Aetobatus narinari", "coral_coast", 6, "#6F98C4", "Rare", "Mid", 10.0, 64.0, 95, 195, 420, 3.2, "acrobatic_leaper", "shrimp_rig", ["Morning", "Noon", "Dusk"], ["Clear"],
     "Gliding effortlessly like a bird through turquoise lagoon water, this dark indigo ray carries a constellation of crisp white rings across its broad diamond wings."),
    ("lantern_berycid", "Splendid Alfonsino", "Beryx splendens", "coral_coast", 5, "#FF5E6C", "Uncommon", "Deep", 0.8, 4.5, 28, 58, 250, 2.1, "deep_diver", "glow_squid", ["Dusk", "Night"], ["Clear", "Overcast", "Rain"],
     "A deep-slope scarlet fish with oversized luminous eyes built to harvest faint twilight rays hundreds of meters below the surface along steep oceanic coral walls."),
    ("biolum_lanternfish", "Deep-Slope Lanternfish", "Myctophum punctatum", "coral_coast", 0, "#75D9FF", "Rare", "Deep", 0.25, 1.4, 16, 36, 360, 2.0, "deep_diver", "glow_squid", ["Night"], ["Clear", "Mist", "Rain"],
     "A real marine wonder equipped with natural photophores along its belly that emit soft cyan bioluminescence for counter-illumination during its nightly upward migration from deep waters."),
    ("sailfish", "Indo-Pacific Sailfish", "Istiophorus platypterus", "coral_coast", 10, "#66B2F0", "Legendary", "Mid", 18.0, 95.0, 155, 290, 680, 3.95, "acrobatic_leaper", "topwater_popper", ["Morning", "Noon", "Dusk"], ["Clear", "Overcast"],
     "Crowned with a towering cobalt-blue dorsal sail taller than its own body depth and a sleek bill. Sailfish work in coordinated pods to herd sardines and perform breathtaking tail-walks."),
    ("oarfish_deep", "Giant Oarfish", "Regalecus glesne", "coral_coast", 7, "#D1F0FF", "Legendary", "Deep", 24.0, 140.0, 240, 480, 820, 4.15, "deep_diver", "glow_squid", ["Dusk", "Night"], ["Mist", "Rain", "Clear"],
     "The longest bony fish known to marine science—a shimmering ribbon of pure silver crowned with a bright crimson dorsal crest that rises occasionally from the deep pelagic drop-off."),
]

fish_list = []
for sp in RAW_SPECIES:
    (fid, name, sci, biome, arch, tint, rarity, depth_zone, min_kg, max_kg,
     min_cm, max_cm, base_val, power, behavior, best_lure, times, weathers, fact) = sp
    fish_list.append({
        "id": fid,
        "name": name,
        "scientific_name": sci,
        "biome": biome,
        "archetype": arch,
        "tint": tint,
        "rarity": rarity,
        "depth_zone": depth_zone,
        "min_kg": min_kg,
        "max_kg": max_kg,
        "min_cm": min_cm,
        "max_cm": max_cm,
        "base_value": base_val,
        "fight_power": power,
        "behavior": behavior,
        "best_lure": best_lure,
        "active_times": times,
        "active_weathers": weathers,
        "description": fact
    })

assert len(fish_list) == 96, f"Expected 96 species, got {len(fish_list)}"

GEAR_DB = {
    "rods": [
        {"id": "rod_0", "name": "Bamboo River Pole", "tier": 0, "cost": 0, "cast_power": 1.0, "tension_control": 1.0, "max_depth_m": 16.0, "desc": "Light hand-wrapped bamboo rod ideal for calm creek banks and shallow pools."},
        {"id": "rod_1", "name": "Fiberglass Spin Rod", "tier": 1, "cost": 180, "cast_power": 1.18, "tension_control": 1.15, "max_depth_m": 22.0, "desc": "Flexible fiberglass blank offering longer casts and forgiving shock absorption."},
        {"id": "rod_2", "name": "Carbon Cast Pro", "tier": 2, "cost": 520, "cast_power": 1.35, "tension_control": 1.32, "max_depth_m": 28.0, "desc": "Crisp high-modulus carbon rod sensitive enough to feel subtle deep-lake nibbles."},
        {"id": "rod_3", "name": "Estuary Master Rod", "tier": 3, "cost": 1450, "cast_power": 1.52, "tension_control": 1.50, "max_depth_m": 34.0, "desc": "Reinforced brackish-water backbone engineered to steer barramundi clear of roots."},
        {"id": "rod_4", "name": "Coastal Heavy Jig", "tier": 4, "cost": 3400, "cast_power": 1.70, "tension_control": 1.72, "max_depth_m": 40.0, "desc": "Saltwater-rated composite rod built for reef drop-offs and explosive pelagic runs."},
        {"id": "rod_5", "name": "Deep Expedition Rod", "tier": 5, "cost": 7200, "cast_power": 1.92, "tension_control": 1.98, "max_depth_m": 46.0, "desc": "Flagship offshore expedition blank capable of taming legendary deep-water giants."}
    ],
    "reels": [
        {"id": "reel_0", "name": "Wooden Hand Spool", "tier": 0, "cost": 0, "reel_speed": 1.0, "drag_smoothness": 1.0, "desc": "Classic manual wooden spool with steady retrieve for gentle freshwater fish."},
        {"id": "reel_1", "name": "Bronze Drag Reel", "tier": 1, "cost": 200, "reel_speed": 1.18, "drag_smoothness": 1.16, "desc": "Smooth bronze gear assembly that eases tension spikes during sudden runs."},
        {"id": "reel_2", "name": "Precision Spin 3000", "tier": 2, "cost": 580, "reel_speed": 1.38, "drag_smoothness": 1.34, "desc": "Multi-bearing spinning reel delivering brisk line recovery and clean clicker feedback."},
        {"id": "reel_3", "name": "Twin-Gear Estuary", "tier": 3, "cost": 1600, "reel_speed": 1.58, "drag_smoothness": 1.54, "desc": "High-torque brass pinion drive built to stand up to brackish tidal heavyweights."},
        {"id": "reel_4", "name": "Saltwater Sealed Pro", "tier": 4, "cost": 3800, "reel_speed": 1.80, "drag_smoothness": 1.76, "desc": "Watertight anodized drag housing built for relentless coral reef and tuna fights."},
        {"id": "reel_5", "name": "Titanium Winch 8000", "tier": 5, "cost": 8000, "reel_speed": 2.05, "drag_smoothness": 2.02, "desc": "Precision marine titanium winch with feather-smooth drag under extreme deep loads."}
    ],
    "lines": [
        {"id": "line_0", "name": "Braided Hemp Twine", "tier": 0, "cost": 0, "strength": 1.0, "safe_zone_bonus": 0.0, "desc": "Simple natural river twine suited for small-to-medium freshwater catches."},
        {"id": "line_1", "name": "Clear Monofilament", "tier": 1, "cost": 160, "strength": 1.25, "safe_zone_bonus": 0.04, "desc": "Subtle stretchy monofilament that cushions sudden head-shakes cleanly."},
        {"id": "line_2", "name": "Braided PE 30lb", "tier": 2, "cost": 480, "strength": 1.55, "safe_zone_bonus": 0.08, "desc": "Thin, zero-stretch braided line that slices cleanly through deep alpine currents."},
        {"id": "line_3", "name": "Fluorocarbon Leader", "tier": 3, "cost": 1350, "strength": 1.90, "safe_zone_bonus": 0.11, "desc": "Abrasion-resistant leader nearly invisible underwater around mangrove roots."},
        {"id": "line_4", "name": "Kevlar Core Marine", "tier": 4, "cost": 3200, "strength": 2.35, "safe_zone_bonus": 0.14, "desc": "Heavy-duty coastal braid built to resist coral ledges and sharp barracuda strikes."},
        {"id": "line_5", "name": "Deep-Water Braid 120lb", "tier": 5, "cost": 6800, "strength": 2.90, "safe_zone_bonus": 0.18, "desc": "Expedition-grade ocean braid widening your safe tension window for apex legends."}
    ],
    "sonars": [
        {"id": "sonar_0", "name": "Surface Polarized Eye", "tier": 0, "cost": 0, "reveal_depth": 10.0, "show_rarity": False, "hotspot_bonus": 0.0, "desc": "Clear surface visibility lets you spot shallow silhouettes and active ripples."},
        {"id": "sonar_1", "name": "Basic Depth Sounder", "tier": 1, "cost": 320, "reveal_depth": 18.0, "show_rarity": False, "hotspot_bonus": 0.08, "desc": "Acoustic pinger highlighting mid-water fish arches and accurate lure depth."},
        {"id": "sonar_2", "name": "Dual-Beam Fish Finder", "tier": 2, "cost": 980, "reveal_depth": 26.0, "show_rarity": True, "hotspot_bonus": 0.16, "desc": "Distinguishes trophy and rare fish echoes with subtle golden sonar rings."},
        {"id": "sonar_3", "name": "HD Side-Scan Sonar", "tier": 3, "cost": 2400, "reveal_depth": 36.0, "show_rarity": True, "hotspot_bonus": 0.25, "desc": "Wide-cone sonar mapping deep ledges, sunken logs, and hidden predator schools."},
        {"id": "sonar_4", "name": "Marine Bathymetry Pro", "tier": 4, "cost": 5200, "reveal_depth": 50.0, "show_rarity": True, "hotspot_bonus": 0.35, "desc": "Full-column oceanography suite revealing deep-slope legends and rare natural morphs."}
    ],
    "boats": [
        {"id": "boat_0", "name": "Wooden Rowboat", "tier": 0, "cost": 0, "speed": 175.0, "stability": 1.0, "trap_slots": 1, "sprite_idx": 0, "desc": "A cozy handcrafted cedar rowboat—quiet on creeks and easy to maneuver near bridges."},
        {"id": "boat_1", "name": "Touring Kayak", "tier": 1, "cost": 650, "speed": 235.0, "stability": 1.15, "trap_slots": 2, "sprite_idx": 1, "desc": "Nimble warm-ochre touring kayak that glides swiftly across wide misty lakes."},
        {"id": "boat_2", "name": "Coastal Motor Skiff", "tier": 2, "cost": 2200, "speed": 310.0, "stability": 1.35, "trap_slots": 3, "sprite_idx": 2, "desc": "Sturdy outboard skiff ideal for navigating tidal mangrove channels and open bays."},
        {"id": "boat_3", "name": "Marine Expedition Boat", "tier": 3, "cost": 5800, "speed": 385.0, "stability": 1.60, "trap_slots": 4, "sprite_idx": 3, "desc": "Full-featured cabin expedition vessel with sonar mast and four fish-trap davits."}
    ],
    "lures": [
        {"id": "earthworm", "name": "Garden Earthworm", "cost": 0, "sink_rate": 1.0, "bite_bonus": 1.05, "preferred_depth": "Shallow", "desc": "Reliable natural bait loved by sunfish, trout, perch, and bottom-foraging catfish."},
        {"id": "bread_dough", "name": "Sweet Grain Dough", "cost": 60, "sink_rate": 0.85, "bite_bonus": 1.10, "preferred_depth": "Shallow", "desc": "Fragrant rolled dough ball irresistible to carp, chub, tench, and grazing mullet."},
        {"id": "spinner_spoon", "name": "Silver Spinner Spoon", "cost": 140, "sink_rate": 1.15, "bite_bonus": 1.18, "preferred_depth": "Mid", "desc": "Flashing hand-hammered spoon that glints in current to trigger trout and salmon."},
        {"id": "topwater_popper", "name": "Wood Surface Popper", "cost": 240, "sink_rate": 0.25, "bite_bonus": 1.24, "preferred_depth": "Shallow", "desc": "Floating carved popper that splashes on twitch to provoke bass, pike, tarpon, and sailfish."},
        {"id": "crankbait", "name": "Diving Minnow Crank", "cost": 420, "sink_rate": 1.20, "bite_bonus": 1.28, "preferred_depth": "Mid", "desc": "Wobbling painted diving lure mimicking fleeing baitfish across mid-depth ledges."},
        {"id": "shrimp_rig", "name": "Coastal Shrimp Rig", "cost": 720, "sink_rate": 1.30, "bite_bonus": 1.32, "preferred_depth": "Mid", "desc": "Lifelike prawn presentation tailored for estuary snappers, red drum, and reef dwellers."},
        {"id": "deep_jig", "name": "Weighted Deep Jig", "cost": 1200, "sink_rate": 1.85, "bite_bonus": 1.38, "preferred_depth": "Deep", "desc": "Fast-sinking flutter jig reaching deep lake basins and coastal drop-offs rapidly."},
        {"id": "glow_squid", "name": "Luminous Squid Jig", "cost": 2100, "sink_rate": 2.05, "bite_bonus": 1.48, "preferred_depth": "Deep", "desc": "Soft photoluminescent deep-water squid lure attracting twilight tuna, lanternfish, and oarfish."}
    ]
}

ACHIEVEMENTS = [
    {"id": "first_catch", "title": "First Cast, First Splash", "desc": "Land your very first fish in Wild Waters.", "metric": "total_catches", "target": 1, "reward": 50},
    {"id": "casts_25", "title": "Seasoned Caster", "desc": "Complete 25 successful casts across any biome.", "metric": "total_casts", "target": 25, "reward": 100},
    {"id": "catches_25", "title": "Creek Regular", "desc": "Catch 25 fish total.", "metric": "total_catches", "target": 25, "reward": 150},
    {"id": "catches_100", "title": "Master Boat Angler", "desc": "Catch 100 fish total.", "metric": "total_catches", "target": 100, "reward": 450},
    {"id": "species_10", "title": "Curious Naturalist", "desc": "Discover 10 unique species in the Fishpedia.", "metric": "unique_species", "target": 10, "reward": 180},
    {"id": "species_30", "title": "Field Biologist", "desc": "Discover 30 unique species in the Fishpedia.", "metric": "unique_species", "target": 30, "reward": 450},
    {"id": "species_60", "title": "Ichthyology Scholar", "desc": "Discover 60 unique species in the Fishpedia.", "metric": "unique_species", "target": 60, "reward": 900},
    {"id": "species_96", "title": "Complete Fishpedia", "desc": "Discover all 96 real-world fish species.", "metric": "unique_species", "target": 96, "reward": 2500},
    {"id": "trophy_first", "title": "Trophy Worthy", "desc": "Land your first Trophy or Giant tier specimen.", "metric": "trophy_catches", "target": 1, "reward": 120},
    {"id": "giant_5", "title": "Heavyweight Collector", "desc": "Land 5 Giant-tier catches.", "metric": "giant_catches", "target": 5, "reward": 400},
    {"id": "morph_first", "title": "Rare Natural Morph", "desc": "Discover an Albino, Melanistic, Golden, or Deep-Glow morph.", "metric": "morph_catches", "target": 1, "reward": 250},
    {"id": "morph_10", "title": "Genetic Marvels", "desc": "Catch 10 rare natural morph specimens.", "metric": "morph_catches", "target": 10, "reward": 750},
    {"id": "legendary_1", "title": "Apex Encounter", "desc": "Successfully land a Legendary species.", "metric": "legendary_catches", "target": 1, "reward": 500},
    {"id": "biome_lake", "title": "Into the Alpine Mist", "desc": "Unlock Misty Pine Lake.", "metric": "biomes_unlocked", "target": 2, "reward": 200},
    {"id": "biome_mangrove", "title": "Tidal Explorer", "desc": "Unlock Mangrove Estuary.", "metric": "biomes_unlocked", "target": 3, "reward": 400},
    {"id": "biome_coral", "title": "Open-Water Voyager", "desc": "Unlock Tropical Coral Coast.", "metric": "biomes_unlocked", "target": 4, "reward": 800},
    {"id": "aquarium_5", "title": "Living Showcase", "desc": "Keep 5 fish swimming in your Personal Aquarium.", "metric": "aquarium_count", "target": 5, "reward": 200},
    {"id": "traps_10", "title": "Patient Trapper", "desc": "Collect 10 passive catches from Fish Traps.", "metric": "trap_catches", "target": 10, "reward": 250}
]

DAILY_REWARDS = [
    {"day": 1, "label": "Day 1", "type": "coins", "amount": 120, "desc": "120 Coins to kick off your morning sail"},
    {"day": 2, "label": "Day 2", "type": "coins", "amount": 200, "desc": "200 Coins for fresh tackle & upgrades"},
    {"day": 3, "label": "Day 3", "type": "coins", "amount": 320, "desc": "320 Coins + Hotspot Luck Boost"},
    {"day": 4, "label": "Day 4", "type": "coins", "amount": 450, "desc": "450 Coins toward your next boat or biome"},
    {"day": 5, "label": "Day 5", "type": "coins", "amount": 600, "desc": "600 Coins for deep-water expedition gear"},
    {"day": 6, "label": "Day 6", "type": "coins", "amount": 800, "desc": "800 Coins expedition bonus"},
    {"day": 7, "label": "Day 7", "type": "coins", "amount": 1500, "desc": "1,500 Coins Grand Weekly Angler Reward"}
]

with open(os.path.join(DATA_DIR, "biomes.json"), "w", encoding="utf-8") as f:
    json.dump({"biomes": BIOMES}, f, indent=2)
with open(os.path.join(DATA_DIR, "fish_database.json"), "w", encoding="utf-8") as f:
    json.dump({"species": fish_list}, f, indent=2)
with open(os.path.join(DATA_DIR, "gear_database.json"), "w", encoding="utf-8") as f:
    json.dump(GEAR_DB, f, indent=2)
with open(os.path.join(DATA_DIR, "achievements.json"), "w", encoding="utf-8") as f:
    json.dump({"achievements": ACHIEVEMENTS}, f, indent=2)
with open(os.path.join(DATA_DIR, "daily_rewards.json"), "w", encoding="utf-8") as f:
    json.dump({"rewards": DAILY_REWARDS}, f, indent=2)

print(f"Generated databases: {len(BIOMES)} biomes, {len(fish_list)} fish species, {len(ACHIEVEMENTS)} achievements.")
