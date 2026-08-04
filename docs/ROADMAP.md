# Roadmap

The first milestone is not "rebuild SwingVision." It is:

> **Record a pickleball match from behind the court, use the Apple Watch to
> mark each point, and automatically produce a trimmed video with a score
> overlay and match statistics.**

That is achievable, genuinely useful on day one, and every Watch tap labels a
rally boundary — building the training dataset the AI versions need.

Each version below is shippable and useful on its own. Do not start a version
until the previous one is something you actually use at the court.

## v1 — Smart manual tracker

No computer vision at all.

- Native iPhone recording (tripod, behind the baseline).
- Apple Watch remote: start/stop, mark point winner, correct previous point,
  mark server, live score display.
- Full pickleball scoring engine (side-out + rally scoring, doubles server
  numbers) as an event log, not a counter.
- Auto-trim dead time between points using Watch-tap boundaries.
- Score overlay burned into the trimmed video.
- Match history + basic stats (points, streaks, rally durations, side-out %).
- Highlight clips keyed off score events.

**Done when:** you record a real match, the Watch never makes you pull out
the phone, and the app hands you a trimmed, score-overlaid video and a stats
sheet without manual editing.

## v2 — Player and court detection

Impressive stats without touching the tiny-ball problem.

- Court corner calibration UI + stored homography per match.
- Player detection and tracking (Vision human detection is the starting
  point) mapped to court coordinates.
- Player position heatmaps, time at the kitchen line, distance traveled.
- Automatic rally start/end detection (player motion + audio), validated
  against Watch taps — this both reduces tapping and measures detector
  accuracy against ground truth.

**Done when:** post-match processing produces position heatmaps and rally
boundaries that roughly match your Watch taps, on your own footage.

## v3 — Ball tracking

The hard one. Prerequisite: an annotated dataset from v1/v2 footage (CVAT).

- Custom small-object detector trained on our own pickleball footage.
- Temporal tracker + physics filtering + trajectory interpolation.
- Bounce detection, serve/return detection, shot direction, rally length,
  approximate ball speed.
- Review UI treats every correction as a new training label.

**Done when:** ball trajectory and bounce placement are right often enough
that shot placement maps are trustworthy without frame-by-frame review.

## v4 — Shot classification

Serve, return, drive, drop, dink, volley, lob, overhead, speed-up.

Combine signals: ball trajectory (v3), player pose (Vision body pose),
player court position (v2), and Watch motion data. Create ML action
classifiers over pose sequences and motion data are the starting point; a
fused model will likely beat any single signal.

## v5 — Automatic scoring and line calls

Only after tracking is reliable:

- Attribute each shot to a player.
- Infer bounces, faults, and rally winners.
- Auto-update score (Watch becomes confirm/veto instead of primary input).
- Close-call review with court-coordinate replay.

Real-time, on-device inference during recording is a v5+ concern and only
where it earns its thermal budget.
