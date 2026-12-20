# Shizuku Zen Garden — Google Play Store Release Checklist

The native **Android (Kotlin + Jetpack Compose)** port is scaffolded under [`android/`](file:///Users/tanvikaheramb/.gemini/antigravity/scratch/MossRake/android) with full feature parity alongside the iOS release:

- **Package / Application ID:** `net.htkenterprises.shizuku`
- **Target / Compile SDK:** `36` (`minSdk = 26`, Android 8.0+)
- **Features Ported:**
  - Real-time embossed sand heightfield (`SandField.kt`) with 3/5/7-tine rake, smooth brush, undo stack, and stone/ripple stamps
  - Organic mineral-speckled river stones, swaying moss tufts with blossoms & dewdrops, fluttering morning butterfly, expanding dewy ripples
  - 7 procedural soothing soundscapes (`AmbientSoundEngine.kt` via `AudioTrack` PCM streaming) + Sleep Timer + Silent mode
  - Granular haptics (`HapticsManager.kt` via `VibrationEffect`)
  - 14 attributed positive quotes with meditative prompts
  - Guided 4-7-8 Breathing Mode, 4 lighting themes (Morning, Golden Hour, Soft Mist, Twilight), Fullscreen Zen Mode
  - Local Account sheet (Sign in / Sign out / Delete Account & Local Data)
  - **Google Play Billing Library 7.1.1** (`BillingManager.kt`) wired for:
    - `net.htkenterprises.shizuku.newyear` → **`$10.00 / year`** (*New Year Offer · 80% off*)
    - `net.htkenterprises.shizuku.annual` → **`$50.00 / year`** (*Annual Membership*)
- **Live Privacy Policy URL:** https://zkrishna12.github.io/shizuku-zen-garden/privacy-policy.html
- **Live Support URL:** https://zkrishna12.github.io/shizuku-zen-garden/support.html

---

## 1. Build the Signed Android App Bundle (`.aab`)

```bash
# Install JDK 17 once (if not installed)
brew install openjdk@17
export JAVA_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"

# Build debug APK to verify
cd android
./gradlew assembleDebug

# Build Play Store App Bundle (.aab)
./gradlew bundleRelease
```

> **Note:** To upload a signed `.aab`, generate an upload keystore (`keytool -genkeypair ...`) and configure `signingConfigs.release` in `android/app/build.gradle.kts` (or sign via Android Studio **Build → Generate Signed App Bundle / APK**).

---

## 2. Google Play Console Setup

1. Create a new app in [Google Play Console](https://play.google.com/console):
   - **App name:** `Shizuku Zen Garden`
   - **Default language:** `English (United States)`
   - **App or game:** `Game` (`Simulation`)
   - **Free or paid:** `Free`
2. **Store Listing:**
   - Upload `512×512` app icon (resize from `android/app/src/main/res/drawable/shizuku_icon.png`), `1024×500` feature graphic, and phone/tablet screenshots.
   - Reuse the description and short description from `APP_STORE_CHECKLIST.md`.
3. **App Content & Policies:**
   - **Privacy Policy:** `https://zkrishna12.github.io/shizuku-zen-garden/privacy-policy.html`
   - **Data safety:** No data collected, no data shared, no ads.
   - **Content rating:** Everyone / PEGI 3 (no violence, no UGC).
4. **Monetize → Subscriptions:**
   - `net.htkenterprises.shizuku.newyear` → **`$10.00 / year`** (base plan: yearly, auto-renewing)
   - `net.htkenterprises.shizuku.annual` → **`$50.00 / year`** (base plan: yearly, auto-renewing)
5. Upload `android/app/build/outputs/bundle/release/app-release.aab` to **Internal testing** → **Production** → **Submit for review**.
