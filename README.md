# Wild Waters: 2D Boat Fishing

A cozy, hand-painted 2D side-scrolling open-water boat fishing & natural Fishpedia adventure for Android (Google Play Store), built with **Godot 4 (GDScript + 2D Shaders)** by **F7 Developer**.

---

## Core Features

### Expansive Split-View 2D World (4 Unlockable Biomes)
Sail freely left and right across crystal-clear layered 2D waters with a split-view camera showing sky, weather, circling seabirds, and your boat above the surface alongside swimming fish silhouettes, reefs, rocks, sunken logs, and swaying god rays below:
1. **Emerald River & Creek** — Freshwater gentle current, mossy banks, wooden bridges *(Starter Biome)*.
2. **Misty Pine Lake** — Wide alpine glacial lake, morning mist, rocky ledges & sunken cedar logs.
3. **Mangrove Estuary** — Brackish tidal channels, dense mangrove roots, and weathered stilt docks.
4. **Tropical Coral Coast** — Sunlit turquoise lagoon, coral reefs, and deep pelagic oceanic drop-off.

### Dynamic Gameplay & 4-Phase Fishing Loop
- **Dynamic Hotspots**: Water surface ripples, rising bubbles, and circling seabirds highlight active rare fish zones.
- **Dynamic Time & Weather Cycle**: Morning, Noon, Dusk, Night + Clear, Overcast, Rain, Mist — each influencing active fish species.
- **Aim & Cast**: Hold & release to arc your lure cleanly toward hotspots with a live dotted trajectory preview.
- **Depth & Lure Action**: Sink bait across Shallow, Mid, and Deep zones; tap **Twitch / Jig** to pulse your lure and draw nearby fish in.
- **Reel Tension Duel**: Species-specific fight behaviors (`steady_pull`, `deep_diver`, `surface_dasher`, `acrobatic_leaper`, `heavy_thrasher`). Manage reel-in vs. release to hold tension smoothly inside the safe green zone until the fish tires.

### 96 Real-World Species, Natural Morphs & Live Aquarium
- **96 Real-World Freshwater, Brackish, Coastal, Pelagic & Deep-Water Species** grounded strictly in real marine and freshwater biology (`data/fish_database.json`).
- **480 Collectible Variations**: 5 natural morphs (`Natural`, `Albino`, `Melanistic`, `Golden Morph`, `Deep-Glow`) + size tiers (`Small`, `Normal`, `Trophy`, `Giant`, `Personal Record` with exact kg & cm).
- **Interactive Fishpedia**: Filter by biome, justified educational biology narratives, habitat, depth, best lure, active windows, personal records, and morph stamps.
- **Personal Aquarium Showcase**: Keep up to 12 favorite catches swimming live in a sunlit glass tank using our 2D sine-wave swim shader.

### Fair Progression & Offline Fish Traps
- **Transparent Coin Upgrades (Zero Gacha / Zero Lootboxes)**: Upgrade Rods, Reels, Lines, Fish Finder Sonar, 8 Lures/Baits, and 4 Hand-Painted Boat Tiers (`Wooden Rowboat` -> `Touring Kayak` -> `Coastal Motor Skiff` -> `Marine Expedition Boat`).
- **Offline Progression**: Deploy up to 4 Fish Traps / Crab Pots per expedition to collect passive catches while away (up to 8 hours), with a clean Welcome Back summary modal.

### Visuals, Shaders & Zero-Instrument Natural Audio
- **Hand-Painted Gouache / Storybook 2D Art** + Custom GLSL 2D shaders:
  - `shaders/fish_swim.gdshader` — Sine-wave tail-swim vertex deformation + natural morph grading + underwater silhouette reveal.
  - `shaders/water_surface.gdshader` — Layered surface ripple reflection & foam shimmer.
  - `shaders/underwater_caustics.gdshader` — Swaying god rays & dancing shallow caustics.
- **Zero-Instrument Natural Soundscape**: Exclusively flowing river, lake breeze, coastal surf, rain on water, distant birds, and crisp physical SFX (cast whoosh, plop, mechanical reel clicker, splash, sonar ping). Zero instrumental background music.

### Standar F7 Developer Compliance
- **Native Portrait (`720x1280`) One-Handed Mobile Ergonomics**: Deep split-view underwater column, uncluttered sky, circular painted medallion icon dock, and big **Rubik Bold / Regular** mobile typography with zero walls of text.
- **Dual Sequential Splash Screen**: Custom *Wild Waters* title splash followed by the official *F7 Developer* portrait brand ident (`assets/brand/f7_splash_portrait.ogv`).
- **Light Mode Default + Theme Settings**: Clean airy daylight cards by default, with live switching to Dark Mode and High-Contrast Field Guide palettes persisted across sessions.
- **Core F7 Screens**: Interactive 4-step Onboarding (skippable after Step 1), Settings, About, Google Play Rate App trigger, Shareable Trophy Catch Card PNG generator, 18 Achievements, and 7-Day Daily Rewards.
- **Policy-Compliant Monetization**: SafeArea AdMob Banner (never overlapping Android navigation bars or controls), frequency-capped non-intrusive Interstitials (never mid-fight), optional Rewarded Ads (2x catch value / 2x trap haul), and **Remove Ads IAP (USD 4.99)** with **Restore Purchase**.
- **Atomic Integrity Save System**: Writes `.tmp` -> `.bak` -> atomic rename with SHA-256 verification.

---

## Project Structure

```text
├── assets/
│   ├── art/        # Hand-painted gouache sprites (boats, fish, biomes, splash, adaptive icons)
│   ├── audio/      # Zero-instrument natural ambience loops & tactile SFX WAVs
│   └── brand/      # Official F7 Developer splash video (.ogv), final frame & SVG mark
├── data/           # Data-driven JSON catalogs (96 species, 4 biomes, gear, achievements, daily)
├── docs/           # Google Play release & monetization checklist
├── scenes/         # Godot 4 scenes (DualSplash.tscn, MainGame.tscn)
├── scripts/
│   ├── autoload/   # GameDatabase, SaveManager, ThemeManager, AudioManager, MonetizationManager
│   ├── gameplay/   # FishingWorld, SwimmingFish
│   └── ui/         # DualSplash, MainGameController, ModalsManager
├── shaders/        # fish_swim.gdshader, water_surface.gdshader, underwater_caustics.gdshader
└── tools/          # Audio synthesis, database generation, art pipeline, economy & headless tests
```

---

## Building & Testing

### Requirements
- **Godot 4.7.2-stable** (compatible with Godot 4.4+) with Android Export Templates installed
- **OpenJDK 21** & **Android SDK** (Platform 35, Build Tools 35+)

### Run Automated Verification
```powershell
# 1. Verify 96-species biology data & economy balance curve
python tools/verify_economy.py

# 2. Run Godot headless runtime & modal smoke test
godot --headless --path . --script res://tools/smoke_test.gd
```

### Export Android APK / Play Store AAB
```powershell
# Fast debug APK (arm64-v8a + armeabi-v7a)
godot --headless --path . --export-debug "Android APK" builds/WildWaters-debug.apk

# Production Play Store AAB (requires Android Build Template + upload keystore — see docs/RELEASE_CHECKLIST.md)
godot --headless --path . --export-release "Android Play Store AAB" builds/WildWaters-release.aab
```

---

## License & Credits
Developed by **F7 Developer**. All marine and freshwater species entries are educational real-world biology references.
