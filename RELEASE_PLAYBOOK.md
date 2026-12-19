# Shizuku Zen Garden — End-to-End Build & App Store Release Playbook

This document captures **everything done from scratch to App Store Review submission** for **Shizuku Zen Garden** (`net.htkenterprises.shizuku`), organized as a reusable checklist so future iOS apps/games can ship in one clean pass without repeating steps or hitting preventable rejections.

---

## 1. Project Identity & Key Details

| Item | Value |
| :--- | :--- |
| **App Store Name** | `Shizuku Zen Garden` *(single word `Shizuku` was already taken)* |
| **Home Screen Display Name** | `Shizuku` |
| **Subtitle** | `Calm Sand & Sounds` |
| **Bundle ID** | `net.htkenterprises.shizuku` |
| **SKU** | `shizuku-ios-001` |
| **Apple App ID** | `6849603540` |
| **Apple Developer Team ID** | `4GJW7SG2NM` (*Krishnaswamy Muniyandi*) |
| **Primary Category** | `Games` → `Simulation` |
| **Price & Availability** | **Free** (`$0.00` USD) · **174 regions** (China mainland excluded) |
| **Age Rating** | `4+` |
| **App Privacy** | `Data Not Collected` |
| **Support Email** | `support@htkenterprises.net` |
| **GitHub Repo** | https://github.com/zkrishna12/shizuku-zen-garden |
| **Live Privacy Policy URL** | https://zkrishna12.github.io/shizuku-zen-garden/privacy-policy.html |
| **Live Support URL** | https://zkrishna12.github.io/shizuku-zen-garden/support.html |
| **Submission ID (v1.0)** | `328e5b22-d929-41b2-ad56-e1b7bf603df8` (`Dec 20, 2026`, `Waiting for Review`) |

---

## 2. Architecture & Code Built (Zero External Dependencies)

Built natively with **Swift, SpriteKit, SwiftUI, AVAudioEngine, CoreHaptics, AuthenticationServices, and StoreKit 2** (`IPHONEOS_DEPLOYMENT_TARGET = 17.0`, iPhone + iPad).

```text
MossRake/
├── MossRakeApp.swift                  # App entry point
├── ContentView.swift                  # Full-bleed SpriteView + frosted HUD, breathing guide, quotes, menus
├── Info.plist                         # Display name, encryption exemption, photo permission
├── PrivacyInfo.xcprivacy              # Apple Privacy Manifest (CA92.1 UserDefaults, no tracking)
├── MossRake.entitlements              # Sign in with Apple capability
├── MossRake.storekit                  # Local StoreKit 2 testing config ($10/yr & $50/yr)
├── Models/GardenModels.swift          # Tools, themes, sizes, sleep timer, 14 mindful quotes
├── Game/
│   ├── SandField.swift                # Real-time heightfield buffer, directional lighting, undo stack
│   └── ZenGardenScene.swift           # SpriteKit garden, stones, moss, butterfly, petals, ripples
├── Audio/
│   ├── AmbientSoundEngine.swift       # Procedural pink-noise audio & 7 soothing soundscapes
│   └── HapticsManager.swift           # CoreHaptics granular grain pulses + UIImpact fallback
├── Services/
│   ├── AuthManager.swift              # Sign in with Apple + local profile + account deletion
│   └── SubscriptionManager.swift      # StoreKit 2 purchase, entitlement refresh, restore
├── Views/
│   ├── ToolDockView.swift             # Frosted bottom tool dock & contextual tine/size pills
│   ├── MindfulQuoteCardView.swift     # Floating quote card with author & meditative prompt
│   ├── AccountSheetView.swift         # Sign in / Sign out / Delete Account sheet
│   └── PaywallSheetView.swift         # Shizuku+ paywall ($10/yr New Year Offer vs $50/yr)
└── Assets.xcassets/                   # AppIcon (1024×1024 procedural PNG), AccentColor, LaunchBackground
```

### Core Features Shipped
- **Embossed Sand Engine:** Directional morning sunlight shading, fine mineral grain, 3/5/7-tine rake, smooth brush, undo stack (12 snapshots).
- **Living Garden:** Organic mineral-speckled river stones (tap/drag/double-tap), swaying moss tufts with blossoms & glistening dewdrops, fluttering interactive butterfly, swaying canopy leaf shadows, drifting petals, dewy ripples.
- **7 Procedural Soundscapes (+ Silent):** Morning Breeze, Gentle Rain, Singing Bowl, Forest Flute, Music Box, Ocean Tide, Evening Lullaby — zero bundled audio files.
- **Wellness Tools:** 14 attributed positive quotes with meditative prompts, Guided 4-7-8 Breathing Mode, Sleep Timer (5/15/30 min fade-out), 4 lighting themes (Morning, Golden Hour, Soft Mist, Twilight), Save Garden Photo, Fullscreen Zen Mode.
- **Monetization & Auth:** Sign in with Apple + Account Deletion (Guideline 5.1.1(v)), StoreKit 2 auto-renewable subscriptions (`Shizuku+`), mandatory auto-renewal disclosures, Restore Purchases, Terms & Privacy links.

---

## 3. Compliance Files Added Upfront (Do These First Next Time)

| File | Why Apple Requires It |
| :--- | :--- |
| `MossRake/PrivacyInfo.xcprivacy` | Avoids `ITMS-91053` upload warnings; declares `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`). |
| `MossRake/Info.plist` | `ITSAppUsesNonExemptEncryption = false` (skips export compliance prompt) + `NSPhotoLibraryAddUsageDescription`. |
| `MossRake/MossRake.entitlements` | Enables `com.apple.developer.applesignin` (required when offering Sign in with Apple). |
| `MossRake.xcodeproj/xcshareddata/xcschemes/MossRake.xcscheme` | Shared scheme linking `MossRake.storekit` for local purchase testing. |
| `docs/privacy-policy.html` & `docs/support.html` | Hosted via **GitHub Pages** (`/docs` on `main`) so URLs return HTTP `200` before review. |
| `.gitignore` | Keeps `build/`, `*.xcarchive`, `*.ipa`, `DerivedData/`, and `xcuserdata/` out of Git. |

---

## 4. Subscriptions Configured (`Shizuku+` · Group ID `22727690`)

| Reference Name | Product ID | Apple ID | Price (USD) | Duration | Description (≤55 chars) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Shizuku+ Annual (New Year Offer)` | `net.htkenterprises.shizuku.newyear` | `6849607030` | **`$10.00 / yr`** | 1 Year | `All sounds, themes, breathing & quotes—80% off now.` |
| `Shizuku+ Annual (Regular)` | `net.htkenterprises.shizuku.annual` | `6849607483` | **`$50.00 / yr`** | 1 Year | `All 7 soundscapes, 4 themes, breathing & quotes.` |

---

## 5. Screenshots Captured (`AppStoreScreenshots/`)

| File | Resolution | Used For |
| :--- | :--- | :--- |
| `01_shizuku_main.png` | `1206 × 2622` | App Store Connect → **iPhone with Dynamic Island (medium display)** |
| `01_shizuku_ipad13.png` | `2064 × 2752` | App Store Connect → **iPad · 13" display** *(required because `TARGETED_DEVICE_FAMILY = "1,2"`)* |
| `02_shizuku_paywall.png` | `1206 × 2622` | **Review Information → Screenshot** on both `Shizuku+` subscriptions |

---

## 6. Issues Hit & Lessons Learned (Skip These Next Time!)

1. **Pre-check App Name availability** before branding everything — single-word `Shizuku` was taken; we finalized on `Shizuku Zen Garden`.
2. **Initialize `sandField` before calling `applyTheme`** — `ContentView.onAppear` ran before `SKScene.didMove(to:)` on startup; added `guard sandField != nil else { return }`.
3. **Register at least 1 physical iOS device early** with **Developer Mode ON** (`Settings → Privacy & Security → Developer Mode`), otherwise Apple cannot generate the initial provisioning profile.
4. **Always capture 13-inch iPad screenshots upfront** if supporting iPad (`TARGETED_DEVICE_FAMILY = "1,2"`), or set iPhone-only (`"1"`).
5. **Keep Subscription Descriptions ≤ 55 characters** (Display Name ≤ 35 chars).
6. **Host Privacy Policy & Support pages on GitHub Pages right away** (don't point to a domain path that falls back to a SPA/Next.js homepage!).
7. **Complete Business → Agreements early:** Paid Apps Agreement, Bank Account, U.S. Tax Forms (W-8BEN + Beneficial Owner), and EU DSA Trader Declaration must all be **`Active`**.
8. **First subscription submission rule:** Submit the `Shizuku+` group and both subscriptions together in the **same Draft Submission** as `iOS App Version 1.0`.
9. **China Mainland compliance:** Exclude China mainland under **App Availability** (174 of 175 regions) to avoid mandatory China Security Assessment / AIGC filings.
10. **Clean simulator status bar:** Launch from Home Screen before capturing review screenshots so no `◀ PreviousApp` breadcrumb appears in the top-left corner.

---

## 7. Fast Command Reference (For Next App)

```bash
# 1. Verify Xcode & simulators
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -version

# 2. Build for iOS Simulator (unsigned)
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project MossRake.xcodeproj -scheme MossRake \
  -destination 'generic/platform=iOS Simulator' -configuration Debug build CODE_SIGNING_ALLOWED=NO

# 3. Build & Archive signed Release for App Store Connect
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project MossRake.xcodeproj -scheme MossRake \
  -destination 'generic/platform=iOS' -configuration Release \
  -archivePath build/Shizuku.xcarchive -allowProvisioningUpdates archive

# 4. Upload Archive to App Store Connect (requires build/ExportOptions.plist)
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -exportArchive -archivePath build/Shizuku.xcarchive \
  -exportOptionsPlist build/ExportOptions.plist \
  -exportPath build/export -allowProvisioningUpdates

# 5. Create GitHub repo, push & enable GitHub Pages on /docs
gh repo create zkrishna12/<repo-name> --public --source=. --remote=origin --push
gh api --method POST repos/zkrishna12/<repo-name>/pages --input - <<< '{"source":{"branch":"main","path":"/docs"}}'
```
