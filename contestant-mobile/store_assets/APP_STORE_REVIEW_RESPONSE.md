# App Store Review Response — Guideline 2.1 (Information Needed)

Use the text below for **both**:
1. Your **App Store Connect → Resolution Center** reply.
2. Your **App Store Connect → App Review Information → Notes** field.

> **Before sending:** Replace the `[FILL IN: ...]` placeholders with your real demo credentials, physical-device video link, and HTCL authorization letter attachment.

---

## Copy-Paste Reply for App Store Connect

Thank you for reviewing **Miss Karnataka** (`com.htcl.feminamissindiakarnataka`). Below is all requested information to complete the review:

### 1. Screen Recording (Physical Device, Latest iOS)
- Recording link / attachment: `[FILL IN: attach video or paste unlisted link]`
- Captured on a physical iPhone running the latest iOS, starting from tapping the app icon on the Home Screen, demonstrating:
  - App launch, Home / Editions / Events / Stage Academy videos
  - Account registration and email/password login
  - Eligibility check, application draft, and portfolio/KYC upload flow (using sample/dummy test images)
  - Account deletion request flow (`Profile → Settings → Request Account Deletion (DPDP)`)
- Note: The app does not contain open public user-generated content feeds or user-to-user messaging. All uploaded portfolio photos and KYC documents are strictly private submissions reviewed internally by authorized Miss Karnataka organizers.

### 2. Purpose and Target Audience
- **Purpose:** Miss Karnataka is the official contestant companion app for the Miss Karnataka pageant (operated by HTCL). It digitizes contestant discovery, eligibility evaluation, application submission, portfolio photo uploads, KYC identity verification, Stage Academy training video viewing, live broadcast replays, and application status notifications.
- **Target Audience:** Prospective and registered contestants applying to participate in Miss Karnataka pageant editions, as well as public viewers following official pageant editions, announcements, and broadcast replays.
- **Value / Problem Solved:** Replaces fragmented manual forms, email attachments, and offline payment follow-ups with a single secure mobile flow where contestants can submit verified applications and track audition progress in real time.

### 3. Setup and Access Instructions (Including Demo Credentials)
- Public browsing (Home, Editions, Events, Stage Academy / Broadcast Replays) works immediately without login.
- For account-gated features (Eligibility, Application Draft, Portfolio Uploads, KYC Vault, Payments, Notifications, Profile & Account Deletion):
  - Sign in using **Email & Password**, **Email OTP**, **Sign in with Apple**, or **Continue with Google** (Phone OTP is also supported for Indian numbers; please use the email/password reviewer account below for predictable testing):
    - **Email:** `[FILL IN: active demo reviewer email]`
    - **Password:** `[FILL IN: active demo reviewer password]`
  - **Account Deletion Path:** Sign in → open **Profile** tab → **Settings** → tap **Request Account Deletion (DPDP)** → confirm **Submit Request**. (This submits a DPDP Act erasure request processed by the organizer backend, which anonymizes user records, removes uploaded media files, and deletes the Firebase Auth identity.)
  - **Sample Files for Testing (if testing uploads):** Any standard JPEG/PNG photo works for the 4 portfolio slots (`CLOSE_UP`, `MID_LENGTH`, `FULL_LENGTH`, `NO_MAKEUP`), and any test JPEG/PNG/PDF works for the KYC document slot (do not upload real government IDs).
  - **Privacy Policy:** `https://htcl.co.in/privacy-policy`

### 4. External Services, Tools, and Platforms
- **Miss Karnataka / HTCL Backend API:** `https://api.femina.maxoratech.in` (applications, eligibility rules, encrypted private media/KYC storage, notifications, DPDP privacy requests)
- **Firebase Authentication** (Google): Email/Password, Email OTP (via backend custom token), Phone OTP, Google Sign-In, and Sign in with Apple
- **Firebase Cloud Messaging (FCM)** (Google): Push notifications for application updates and edition announcements
- **YouTube** (`youtube_player_iframe`): Embedded Stage Academy training lessons and official edition live/replay broadcasts

### 5. Regional Differences
- The app functions consistently across all regions technically (all public screens, email/password authentication, account management, and video playback work worldwide).
- Contest **eligibility rules** apply specifically to Karnataka / Indian pageant rules. Phone OTP sign-in is intended primarily for Indian mobile numbers; email/password sign-in works globally.

### 6. Industry / Third-Party Material Authorization
- Attached / linked authorization documentation: `[FILL IN: attach signed Letter of Authorization from HTCL / Miss Karnataka / brand rights holder]`
- This documentation confirms authorization to publish the official **Miss Karnataka** app (`com.htcl.feminamissindiakarnataka`), use associated pageant branding, and collect contestant applications, portfolio photos, and KYC verification documents under India's DPDP Act.

### 7. In-App Purchase (IAP)
- **Apple In-App Purchase is NOT implemented**, and no third-party payment SDK (such as Razorpay) is active in this build.
- No payments, digital goods, subscriptions, virtual coins, ad removals, or locked digital features are sold inside the app.

---

## Pre-Submission Manual Checklist (Cannot Be Done in Code)
- [ ] **Record physical-device video** on latest iOS (start from Home Screen icon; show launch, browsing, login, sample upload, and `Settings → Request Account Deletion (DPDP)`).
- [ ] **Create/verify demo Email + Password account** (test it on a fresh install without SMS OTP).
- [ ] **Attach signed brand/organizer authorization letter** from HTCL / rights holder for **Miss Karnataka** / `com.htcl.feminamissindiakarnataka`.
- [ ] **Review App Store screenshots** (`store_assets/screenshots/ios/`): consider replacing `06_contestant_signin_1290x2796.png` with an active in-app screen (e.g., Journey, Portfolio, or Stage Academy) to satisfy **Guideline 2.3.3** (avoid login-focused screenshots).
- [ ] **Update App Store Connect → App Privacy** to match `ios/Runner/PrivacyInfo.xcprivacy` (add `Device ID`, `Sensitive Info`, `Other Data Types` — Razorpay has been commented out/removed, so no Payment Info or Razorpay SDK data types are needed), then click **Publish**.
- [ ] **Confirm live Privacy Policy (`https://htcl.co.in/privacy-policy`)** explicitly mentions Firebase Auth/FCM, KYC storage, and account deletion.
- [ ] **Before April 2027:** Upgrade to **Xcode 27+** (iOS 27 SDK) for future uploads.
