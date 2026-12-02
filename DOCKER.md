# Running Learning_System on macOS 13 (Ventura) and Later Versions

## Important Platform Note
Apple's iOS SDK, `SwiftUI`, and the iOS Simulator run exclusively inside Xcode on macOS — Linux Docker containers cannot compile or run UI-bound iOS app binaries.

To ensure consistent behavior across **macOS 13 (Ventura / Xcode 14.1+)** and **later macOS versions (macOS 14+ / Xcode 15–26)**, this project provides:
1. **iOS 16.1+ Xcode Project (`Learning_System.xcodeproj`)**: Uses Xcode 14-compatible project format (`objectVersion = 56`), Swift 5.7+ syntax (`PreviewProvider`, `NavigationStack`, `ObservableObject`, completion handlers), and `firebase-ios-sdk` (`9.6.0` pinned in `Package.resolved`, with `#if canImport(FirebaseFirestoreSwift)` / `#if canImport(FirebaseAppCheck)` guards for newer Firebase SDKs too).
2. **Dockerized Swift 5.7 Logic Verifier (`Dockerfile` / `swift-verify`)**: Compiles and tests `Learning_System/Models.swift` (`Codable` serialization, search filtering, and read-permission rules) on Swift 5.7 inside Docker on any macOS 13+ host (Intel or Apple Silicon).
3. **Dockerized Firebase Local Emulator Suite (`docker-compose.yml` / `firebase-emulator`)**: Runs Auth (`9099`), Firestore (`8080`), and the Emulator UI (`4000`) identically across macOS 13 and newer macOS hosts.

---

## 1. Run Swift Model & Permission Verification in Docker

```bash
docker compose run --rm swift-verify
```

Or with plain Docker:

```bash
docker build -t learning-system-verify .
docker run --rm learning-system-verify
```

---

## 2. Optional: Run Local Firebase Emulators in Docker

```bash
docker compose up firebase-emulator
```

- Emulator UI: `http://localhost:4000`
- Auth Emulator: `localhost:9099`
- Firestore Emulator: `localhost:8080`

To connect the iOS app in Xcode to the Dockerized emulators instead of cloud Firebase, edit your Xcode Scheme (**Product > Scheme > Edit Scheme... > Run > Arguments > Arguments Passed On Launch**) and add:

```text
-useEmulator
```

---

## 3. Running the iOS App in Xcode (macOS 13 Ventura & Later)

1. Open `Learning_System.xcodeproj` in Xcode (Xcode 14.1+ on macOS 13, or Xcode 15/16/26 on newer macOS).
2. Wait for Swift Package Manager to resolve `firebase-ios-sdk`.
3. Ensure `GoogleService-Info.plist` is present in `Learning_System/` and Email/Password Authentication + Cloud Firestore are enabled in your Firebase Console.
4. Select an iOS 16.1+ Simulator and press **Cmd + R**.
