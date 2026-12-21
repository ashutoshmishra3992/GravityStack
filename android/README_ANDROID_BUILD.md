# Gravity Stack — Android API 36 Build & Plugin Guide

## Project Identifiers
- **Application Name**: `Gravity Stack`
- **Package Name**: `com.appsnweb.gravitystack`
- **Engine**: Godot `4.8-stable` (GDScript, GL Compatibility renderer)
- **Min SDK**: `24`
- **Target SDK**: `36` (Android 16 / Google Play compliance)
- **Edge-to-Edge**: Enabled in `export_presets.cfg`; UI insets handled dynamically via `src/ui/safe_area_adapter.gd` using `DisplayServer.get_display_safe_area()`.

## Verified Local Toolchain
- **JDK**: Microsoft OpenJDK 21 (`JAVA_HOME`)
- **Android SDK**: `android-36` + build-tools `36.0.0` (`ANDROID_HOME`)
- **Godot 4.8-stable**: `%LOCALAPPDATA%\Programs\Godot\Godot_v4.8-stable_win64.exe`

## 1. Install Android Export Templates & Build Template
1. Open `C:\Projects\GravityStack\project.godot` in Godot 4.8-stable.
2. Go to **Editor -> Manage Export Templates -> Download and Install** for `4.8-stable`.
3. Configure **Editor -> Editor Settings -> Export -> Android**:
   - Java SDK Path: `C:\Users\AshutoshMishra\AppData\Local\Programs\Microsoft\jdk-21.0.12.101-hotspot`
   - Android SDK Path: `C:\Users\AshutoshMishra\AppData\Local\Android\Sdk`
4. Go to **Project -> Install Android Build Template** (creates `res://android/build/`).
5. Verify `res://android/build/config.gradle` targets `targetSdkVersion = 36` and `compileSdkVersion = 36`.

## 2. Wire Native Android Plugins (Production Monetization & Analytics)
The GDScript singletons already auto-detect these native singletons and enforce all business rules + offline fallbacks:

| Singleton | Expected Plugin Name | Purpose |
|---|---|---|
| `AdManager` (`src/autoload/ad_manager.gd`) | `PoingGodotAdMob` | AdMob Interstitial (Game Over only, run >= 2, 150s cooldown) & Rewarded (`second_chance`, `shake`, `swap`) |
| `BillingManager` (`src/autoload/billing_manager.gd`) | `GodotGooglePlayBilling` | SKUs: `remove_ads`, `theme_neon`, `theme_zen`, `theme_candy`, `theme_bundle` |
| `AnalyticsManager` (`src/autoload/analytics_manager.gd`) | `FirebaseAnalytics` | Events: `game_start`, `merge_tier`, `hazard_used`, `game_over`, `rewarded_ad_watched`, `interstitial_shown`, `iap_purchased` |

### AdMob Setup (Poing Studios Godot AdMob Plugin)
- Download the Godot 4.x compatible Poing Studios AdMob plugin into `addons/admob/` and enable it in **Project -> Project Settings -> Plugins**.
- Replace test IDs in `src/autoload/ad_manager.gd` with your live AdMob App/Ad Unit IDs before release.

### Firebase Analytics Setup
- Register `com.appsnweb.gravitystack` in Firebase Console.
- Place downloaded `google-services.json` in `android/build/` (gitignored).
- Bundle the Firebase Analytics Godot 4 Android plugin `.aar` in `addons/` and enable it in the Android export preset.

### Google Play Billing Setup
- Install the official Godot 4 `GodotGooglePlayBilling` plugin `.aar` into `addons/`.
- Create these exact non-consumable products in Google Play Console:
  - `remove_ads` ($2.99)
  - `theme_neon` ($0.99)
  - `theme_zen` ($0.99)
  - `theme_candy` ($0.99)
  - `theme_bundle` ($2.49)

## 3. Build & Install Debug APK
```powershell
& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path C:\Projects\GravityStack --export-debug "Android" build/android/gravity_stack.apk
adb install -r C:\Projects\GravityStack\build\android\gravity_stack.apk
```
For Google Play release upload, switch `gradle_build/export_format=1` (`.aab`) in `export_presets.cfg` and configure your release keystore in **Project -> Export -> Android -> Keystore**.
