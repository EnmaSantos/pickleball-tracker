# ios/

## PickleballKit

Pure-Swift package holding logic shared by the iPhone and Watch apps. No UI,
no SwiftData, no platform dependencies — everything here must run under
`swift test` on any machine.

Currently: the **scoring engine** — the event-sourced fold described in
[DATA_MODEL.md](../docs/DATA_MODEL.md). Score state is never stored; it is
computed from `MatchEvent` logs by `ScoringEngine.state(of:config:at:)`.
Supports side-out and rally scoring, singles and doubles, the 0-0-2 start,
corrections via superseding events, and score-at-any-timestamp queries for
video overlays.

```bash
cd ios/PickleballKit
swift test
```

## Xcode project (not yet created)

The app targets must be created in Xcode on a Mac:

1. New project → iOS App, name `Pickleball`, interface SwiftUI, save into
   `ios/` (creates `ios/Pickleball.xcodeproj`).
2. File → New → Target → watchOS → Watch App for existing iOS app.
3. Add the local package: File → Add Package Dependencies → Add Local →
   select `ios/PickleballKit`, link `PickleballKit` to both targets.

Per [ROADMAP.md](../docs/ROADMAP.md) v1, the iPhone app owns recording
(AVFoundation), review, and SwiftData persistence; the Watch app owns
start/stop, point marking, correction, and live score via WatchConnectivity.
