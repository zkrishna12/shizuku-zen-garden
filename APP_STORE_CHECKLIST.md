# Shizuku — Calm Sand & Sounds · App Store Submission Guide

Everything technical is built, rebranded to **Shizuku**, and verified with a clean **Release iOS device (`arm64`)** build:
- **Bundle ID:** `net.htkenterprises.shizuku`
- **Display Name:** `Shizuku`
- **Subscriptions:** `net.htkenterprises.shizuku.newyear` (`$10.00/yr`) & `net.htkenterprises.shizuku.annual` (`$50.00/yr`)
- **Sign in with Apple entitlement:** `MossRake/MossRake.entitlements`
- **Privacy Manifest:** `MossRake/PrivacyInfo.xcprivacy` (`CA92.1` for `UserDefaults`, no tracking, no collected data)
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false`
- **Support Email:** `support@htkenterprises.net`
- **Privacy Policy & Support HTML:** `docs/privacy-policy.html` & `docs/support.html`

---

## App Store Connect Metadata (Ready to Paste)

- **Name:** `Shizuku`
- **Subtitle (≤30 chars):** `Calm Sand & Sounds`
- **Primary Category:** `Games` → `Simulation`
- **Secondary Category (optional):** `Health & Fitness`
- **Age Rating:** `4+`
- **Privacy Policy URL:** `https://htkenterprises.net/shizuku/privacy-policy.html` *(host `docs/` here)*
- **Support URL:** `https://htkenterprises.net/shizuku/support.html`
- **Privacy Label:** `Data Not Collected` (all garden saves stay on-device in `UserDefaults`)

### Promotional Text (≤170 chars)
> Rake sunlit sand, place mossy stones, listen to 7 soothing soundscapes, and pause for a mindful breath. New Year Offer: $10/yr (80% off $50/yr).

### Keywords (≤100 chars)
> zen,garden,sand,rake,calm,relax,meditation,breathing,sounds,rain,mindful,stress,cozy,sleep,flute

### Description
> Step into **Shizuku**, a serene botanical zen garden designed to calm the mind and soothe the senses.
>
> Drag your fingers across embossed cream sand with a bamboo rake, arrange mineral-speckled river pebbles, paint swaying moss tufts and tiny blossoms, and send dewy ripples drifting outward. No scores, no ads, no timers—just quiet tactile calm.
>
> **Features:**
> - **Real-time embossed sand engine** with directional morning sunlight and fine mineral grain
> - **5 tactile tools:** Rake (3, 5, and 7-tine), Smooth, Stone, Moss, and Ripple
> - **7 soothing procedural soundscapes:** Morning Breeze, Gentle Rain, Singing Bowl, Forest Flute, Music Box, Ocean Tide, and Evening Lullaby
> - **Mindful Moments:** 14 curated positive quotes paired with gentle meditative reflections and attributed authors
> - **Guided 4-7-8 Breathing Mode** with calm visual pacing and ripple cues
> - **4 lighting themes:** Morning, Golden Hour, Soft Mist, and Twilight
> - **Sleep Timer** (`5`, `15`, or `30 min`) with a soft fade to silence
> - **Living garden charm:** fluttering morning butterfly (tap to sparkle!), swaying canopy leaf shadows, drifting petals, and glistening dewdrops
> - **Core Haptics**, Undo, Save Garden Photo, Fullscreen Zen Mode, and automatic on-device persistence

---

## Final 3 Clicks in Xcode & App Store Connect

1. In **Xcode → Signing & Capabilities** (already open): select your **Team** (`Krishnaswamy Muniyandi`).
2. Select **Any iOS Device (arm64)** → **Product → Archive** → **Distribute App → App Store Connect → Upload**.
3. In **App Store Connect**:
   - Create the subscription group **`Shizuku+`** with:
     - `net.htkenterprises.shizuku.newyear` → **$10.00 / year** (New Year Offer)
     - `net.htkenterprises.shizuku.annual` → **$50.00 / year** (Regular Annual)
   - Upload the screenshots from `AppStoreScreenshots/`.
   - Host `docs/` at `https://htkenterprises.net/shizuku/` (or update the Privacy Policy URL in `PaywallSheetView.swift` if hosted elsewhere).
   - Click **Submit for Review**.
