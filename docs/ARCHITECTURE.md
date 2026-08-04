# Architecture

A SwingVision-style system for pickleball: record a match, track the ball and
players, identify shots, generate stats, keep score, and control recording from
an Apple Watch.

This document describes the target system. See [ROADMAP.md](ROADMAP.md) for the
order we actually build it in — most of this doc is *not* version 1.

## Guiding decisions

1. **The recording app is native iOS, not a PWA.** Long-duration capture,
   camera control (frame rate, exposure lock), thermal management, Core ML /
   Neural Engine inference, Vision object tracking, local video files, and
   WatchConnectivity all require native. The web app is the analytical
   dashboard, not the camera.
2. **Post-match processing before real-time.** Offline analysis can look at
   future frames, run larger models slower than real time, and let the user
   correct mistakes. Real-time line calls are the final boss, not v1.
3. **Court coordinates, not pixels.** Every detection is mapped through a
   homography into a normalized court frame as early as possible. All stats,
   storage, and rendering downstream speak court coordinates.
4. **Every manual input is future training data.** Watch taps that mark point
   endings, score corrections, and user-edited detections are stored as labeled
   events against video timestamps. The app's own use quietly builds the
   dataset needed to train the models for later versions.

## System components

```
┌─────────────────────────┐        ┌──────────────────────┐
│  iPhone app (Swift)     │◀──────▶│  Watch app (Swift)   │
│  record · calibrate ·   │ Watch  │  start/stop · score  │
│  on-device inference ·  │ Conn.  │  mark point · serve  │
│  review/correct         │        └──────────────────────┘
└───────────┬─────────────┘
            │ upload video + events
            ▼
┌─────────────────────────┐        ┌──────────────────────┐
│  Supabase               │◀──────▶│  Python worker       │
│  Postgres · Auth ·      │        │  FastAPI · PyTorch · │
│  Storage (video/clips)  │        │  OpenCV · YOLO ·     │
└───────────┬─────────────┘        │  FFmpeg              │
            │                      └──────────────────────┘
            ▼
┌─────────────────────────┐
│  Web dashboard (React)  │
│  stats · heatmaps ·     │
│  clips · match editing  │
└─────────────────────────┘
```

### iPhone app (recorder)

Swift, SwiftUI, AVFoundation, Vision, Core ML, SwiftData, WatchConnectivity.
Metal only if profiling demands it.

Responsibilities:

- Record the court (behind-the-baseline framing, tripod assumed).
- Court corner calibration (manual tap-the-corners first; auto-detect later).
- Receive Watch events (point ended, score correction, server change) and
  stamp them against the recording timeline.
- Post-match: run detection passes (players first, ball later), produce the
  match timeline, trim dead time, cut highlight clips.
- Review UI: user confirms/corrects rallies, scores, and detections.
- Sync structured results + video/clips to Supabase.

Everything must work fully offline; sync is a background concern, never a
gate on recording or reviewing a match.

### Watch app (remote + sensor)

SwiftUI, WatchConnectivity, Core Motion, optionally HealthKit workout session
(which also keeps the app alive and the screen reachable during play).

v1 scope: start/stop recording, show current score, mark point winner,
correct previous point, mark who serves. Later: motion data (accelerometer +
gyro) recorded during rallies as a second signal for shot classification —
Apple's Create ML supports activity classifiers over exactly this data.

Watch inputs are the ground-truth spine of the whole system: a tap at point
end is a labeled rally boundary in the video.

### Web dashboard

React, TypeScript, Vite, Tailwind, TanStack Router + Query, Recharts,
vite-plugin-pwa. Reads from Supabase. Match history, stat dashboards,
placement/position heatmaps, clip viewing and sharing, match editing on a big
screen. Never touches raw video processing.

### Backend

Supabase (Postgres, Auth, Storage) as the system of record for structured
data and blob storage for video/clips. A Python worker (FastAPI, PyTorch,
OpenCV, Ultralytics YOLO, FFmpeg) for processing that outgrows the phone —
batch re-analysis with bigger models, dataset export for training, clip
rendering at scale.

Note on cost: full match videos are large and Supabase storage is priced per
GB. Default to keeping full-resolution video on-device, uploading only
trimmed rally clips + events + thumbnails. Full-video upload is an opt-in
per match, not the default.

## The vision pipeline

Player detection is comparatively easy (Vision's built-in human detection is
a strong start). The ball is the hard problem: a pickleball is a few pixels
wide from behind the baseline, fast, motion-blurred, occluded by players, and
similar in color to court lines. A single-frame generic detector will not
solve it. The pipeline is temporal:

```
Frame detector (custom-trained, small-object-tuned)
      ↓
Candidate ball positions per frame (many, noisy)
      ↓
Temporal tracker (associate candidates across frames)
      ↓
Physics / trajectory filtering (reject impossible motion)
      ↓
Bounce & contact inference (trajectory discontinuities)
      ↓
Homography → court coordinates
```

Court geometry feeds back into filtering: a "ball" candidate below the court
plane or teleporting across the frame is rejected. Brief disappearances are
bridged by trajectory interpolation.

Training data comes from our own recorded matches: CVAT for annotation,
Watch-tap rally boundaries to slice video into labeled rally segments, and
every user correction in the review UI banked as a supervised example.

## Court calibration and homography

The user taps the four court corners on the first frame (auto-detection can
replace this later — the geometry stays the same). From those four
correspondences we compute a perspective transform from image space to a
normalized court frame:

```
Camera image                    Standard court map
     /---------/                  +----+----+
    /         /        →          | NVZ|    |     x ∈ [0,1] across the court
   /---------/                    +----+----+     y ∈ [0,1] baseline→baseline
```

All detections are stored in these normalized coordinates (see
[DATA_MODEL.md](DATA_MODEL.md)), which makes every downstream feature —
placement maps, kitchen-time stats, in/out estimates, serve placement,
distance traveled — a pure function of stored events, independent of camera
position. The camera is assumed static per recording; a calibration is stored
per match (re-calibrate if the tripod moves).

## Scoring model

Pickleball scoring is stateful enough to deserve its own module, shared
conceptually between Watch, iPhone, and web:

- Traditional side-out scoring (only serving team scores; doubles server
  numbers, "0-0-2" start) **and** rally scoring as a match setting.
- Score state = (team scores, serving team, server number, side).
- Every score change is an *event* with a timestamp, never a mutation of a
  bare counter — the score at any video timestamp is a fold over events,
  which is what makes "correct the previous point" from the Watch trivial
  and keeps score overlays in sync with video.

## Repository layout

Monorepo — this is a personal project and the pieces co-evolve:

```
pickleball-tracker/
  docs/            architecture, roadmap, data model
  ios/             Xcode project: iPhone + Watch targets, shared Swift package
  web/             React dashboard
  backend/         Supabase config, migrations, edge functions
  ml/              Python: worker service, training, notebooks, annotation tooling
```

Split anything out later only if it earns it.
