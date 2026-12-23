# Google Play Release Checklist — Wild Waters: 2D Boat Fishing (F7 Developer)

Follow this checklist before uploading a production `.aab` to the Google Play Console.

## 1. Android Build & Signing Configuration
- [ ] **Package Name**: `com.f7developer.wildwaters` (verified in `export_presets.cfg`).
- [ ] **Version Code & Name**: Increment `version/code` and `version/name` before each upload.
- [ ] **ABIs**: Both `arm64-v8a` and `armeabi-v7a` enabled (64-bit Google Play compliant).
- [ ] **Target SDK**: `target_sdk = 35` (Android 15), `min_sdk = 24`.
- [ ] **Install Gradle Build Template** (for `.aab` & native AdMob/Billing plugins):
  - In Godot Editor: **Project -> Install Android Build Template...**
- [ ] **Release Upload Keystore**:
  - Configure your F7 Developer upload keystore in **Editor Settings -> Export -> Android -> Release Keystore** (never commit `.jks`/`.keystore` files or passwords to Git).

## 2. AdMob Production Setup (Google Play Policy-Compliant)
- [ ] Install the official Godot 4 AdMob Android plugin (e.g. `PoingGodotAdMob`) into `android/plugins/`.
- [ ] Replace the official Google test IDs in `scripts/autoload/MonetizationManager.gd` with your live F7 Developer AdMob App ID & Ad Unit IDs:
  - `ADMOB_BANNER_ID`
  - `ADMOB_INTERSTITIAL_ID`
  - `ADMOB_REWARDED_ID`
- [ ] Verify Banner Ad remains inside SafeArea top margin and never overlaps Android native gesture/navigation bars or gameplay touch buttons.
- [ ] Verify Interstitial frequency cap (3-minute cooldown & minimum 5 catches, never shown mid-fight).
- [ ] Verify Rewarded Ads remain 100% opt-in.

## 3. Google Play Billing (Remove Ads IAP — USD 4.99)
- [ ] Install `GodotGooglePlayBilling` v2 plugin in `android/plugins/`.
- [ ] In Google Play Console -> **Monetize -> Products -> In-app products**, create a **non-consumable** product:
  - **Product ID**: `remove_ads_499`
  - **Price**: `USD 4.99`
  - **Title**: `Remove Ads Forever`
  - **Description**: `Permanently removes all banner and interstitial ads in Wild Waters: 2D Boat Fishing.`
- [ ] Test both **Purchase** and **Restore Purchase** on a License Tester Google account in the Internal Testing track.

## 4. Store Listing & Compliance Assets
- [ ] **Play Store High-Res Icon (512x512)**: `assets/art/icons/icon_512.png`
- [ ] **Adaptive Launcher Icon**: `assets/art/icons/adaptive_foreground.png` & `adaptive_background.png`
- [ ] **Dual Splash Screen Verified**:
  1. *Wild Waters: 2D Boat Fishing* title splash
  2. Official *F7 Developer* ident (`assets/brand/f7_splash.ogv`)
- [ ] **Content Rating & Target Audience**: All Ages / Nature & Casual Simulation (no violence, no gambling/lootboxes, no occult themes).
- [ ] **Audio Check**: Confirm strictly natural water/wind/wildlife soundscapes & SFX only (zero musical instruments).
- [ ] **Data Safety Form**: Declare AdMob advertising ID & local-only save storage; link F7 Developer Privacy Policy URL.
