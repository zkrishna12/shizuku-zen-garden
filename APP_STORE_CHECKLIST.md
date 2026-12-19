# MossRake — Final App Store Submission Guide

Everything technical is already built and verified in this project — including **Sign in with Apple** entitlements, **StoreKit 2** (`$50/yr` regular & `$10/yr` New Year Offer), a shared Xcode scheme with `MossRake.storekit` attached, export compliance (`ITSAppUsesNonExemptEncryption = false`), photo save permission, and ready-to-host **Privacy Policy** & **Support** HTML pages.

---

## Only 4 Things You Need to Fill In

1. **Apple Developer Team & Unique Bundle ID** (in Xcode → *Signing & Capabilities*):
   - Select your paid Apple Developer **Team**
   - Change Bundle ID if `com.mossrake.game` is already taken (e.g., `com.yourname.mossrake`)
2. **Support Email & Hosted Policy URLs**:
   - Replace `YOUR_SUPPORT_EMAIL` inside [docs/privacy-policy.html](file:///Users/tanvikaheramb/.gemini/antigravity/scratch/MossRake/docs/privacy-policy.html) and [docs/support.html](file:///Users/tanvikaheramb/.gemini/antigravity/scratch/MossRake/docs/support.html).
   - Host the `docs/` folder (e.g., GitHub Pages or Netlify) and put the live Privacy Policy URL into [PaywallSheetView.swift](file:///Users/tanvikaheramb/.gemini/antigravity/scratch/MossRake/MossRake/Views/PaywallSheetView.swift) (replacing `https://example.com/mossrake-privacy`).
3. **Create the 2 Subscriptions in App Store Connect**:
   - Subscription Group: `MossRake+`
   - `com.mossrake.game.newyear` → **\$10.00 / year** (New Year Offer)
   - `com.mossrake.game.annual` → **\$50.00 / year** (Regular Annual)
4. **Upload Screenshots & Press Submit**:
   - In Xcode: select **Any iOS Device (arm64)** → **Product → Archive** → **Distribute App → App Store Connect → Upload**.
   - In App Store Connect: upload 6.7" iPhone (and optional 13" iPad) screenshots, paste the metadata below, and click **Submit for Review**.

---

## Ready-to-Paste App Store Metadata

- **Name:** `MossRake`
- **Subtitle:** `Calm Zen Sand Garden & Sounds`
- **Primary Category:** `Games` → `Simulation`
- **Age Rating:** `4+`
- **Promotional Text:**
  > Rake morning sand, place mossy stones, listen to 7 soothing soundscapes, and pause for a mindful breath. Claim the New Year Offer: $10/yr (80% off $50/yr).
- **Keywords:**
  > zen,garden,sand,rake,calm,relax,meditation,breathing,sounds,rain,mindful,stress,cozy,sleep,flute
