# Miss Karnataka — Contestant Mobile Application

Official Flutter mobile application for Miss Karnataka contestants, built with **MVVM + Riverpod + Repositories + go_router + Dio** against the canonical REST API (`/api/v1`) defined in `packages/api-contracts/openapi.yaml`.

## Architecture

- **Presentation (`features/*/presentation/screens`)**: Stateless/Consumer views rendering `ViewState<T>` and dispatching actions.
- **ViewModels (`features/*/presentation/view_models`)**: Riverpod `StateNotifier` classes managing immutable 8-state unions (`InitialState`, `LoadingState`, `LoadedState`, `EmptyState`, `SubmittingState`, `SuccessState`, `RecoverableErrorState`, `FatalErrorState`).
- **Domain (`features/application/domain`)**: Eligibility evaluation helper and 5-step checklist computation without overriding server authority.
- **Repositories (`features/*/data/repositories`)**: Typed abstractions backed by centralized `ApiClient` (Dio).
- **Design System (`core/design_system`)**: Centralized colors, typography, spacing, radii, shadows, gradients, motion curves, reusable components, and reduced-motion-aware animations.

## Environment Setup

No backend secrets or private keys are embedded in this app.

### Run Development (Default Local API)
```bash
# Start backend services from repository root first:
# ./start.sh

cd apps/contestant-mobile
flutter pub get
flutter run -t lib/main_dev.dart
```

- iOS Simulator connects to `http://localhost:3000/api/v1`
- Android Emulator connects to `http://10.0.2.2:3000/api/v1`
- Override API URL: `--dart-define=MK_API_BASE_URL=http://192.168.1.10:3000/api/v1`

### Staging & Production Builds
```bash
flutter run -t lib/main_staging.dart --dart-define=MK_ENV=staging
flutter build ipa -t lib/main_prod.dart --dart-define=MK_ENV=production
flutter build appbundle -t lib/main_prod.dart --dart-define=MK_ENV=production
```

## Firebase & Razorpay Configuration (Dev / Staging / Production)

- **Native Firebase Config:** Place `GoogleService-Info.plist` in `ios/Runner/` and `google-services.json` in `android/app/`.
- **Runtime `--dart-define` Firebase Options (optional alternative to plist/json):**
  ```bash
  flutter run -t lib/main_dev.dart \
    --dart-define=MK_ENABLE_FIREBASE=true \
    --dart-define=MK_FIREBASE_API_KEY=... \
    --dart-define=MK_FIREBASE_APP_ID=... \
    --dart-define=MK_FIREBASE_MESSAGING_SENDER_ID=... \
    --dart-define=MK_FIREBASE_PROJECT_ID=miss-karnataka-demo-01
  ```
- **Firebase Auth Emulator (local dev):**
  ```bash
  flutter run -t lib/main_dev.dart \
    --dart-define=MK_FIREBASE_AUTH_EMULATOR_HOST=localhost \
    --dart-define=MK_FIREBASE_AUTH_EMULATOR_PORT=9099
  ```
- Enable Firebase App Check (`Play Integrity` on Android, `App Attest` on iOS) to satisfy `APP_CHECK_MODE=enforce` in staging/production.
- Razorpay checkout key (`checkoutKeyId`) is returned dynamically by `POST /api/v1/events/{eventId}/applications/{applicationId}/payment-orders`.

## Testing

```bash
cd apps/contestant-mobile
flutter analyze
flutter test
```
