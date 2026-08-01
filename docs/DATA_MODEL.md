# Data model

Two principles:

1. **Everything is an event against the recording timeline.** Score, rally
   boundaries, detections, corrections — all timestamped events. Derived
   state (current score, stats, heatmaps) is computed by folding over events,
   never stored as the source of truth. This is what makes "correct the
   previous point," score overlays, and re-analysis with better models all
   cheap.
2. **Positions are normalized court coordinates.** `x ∈ [0,1]` across the
   court width, `y ∈ [0,1]` baseline to baseline, produced by the per-match
   homography. Pixels never leave the vision layer.

## Core entities

```
Player        id, name
Match         id, started_at, location, scoring_mode (sideout|rally),
              format (singles|doubles), teams (player ids)
Recording     id, match_id, local_url, remote_url?, duration,
              calibration (4 image-space corner points + derived homography)
Game          id, match_id, index, target_score (11|15|21), win_by_2
Rally         id, game_id, start_ts, end_ts, winner_team,
              source (watch_tap | detected | corrected)
Event         id, match_id, ts, type, payload (jsonb), source
Detection     id, recording_id, ts, kind (ball|player|bounce), court_x,
              court_y, confidence, model_version, superseded_by?
Clip          id, rally_id, url, kind (rally|highlight)
```

Timestamps (`ts`) are seconds from recording start, not wall-clock — they
must line up with video frames. Wall-clock lives on the Match.

## Events

`Event.type` is an open enum; v1 needs:

| type              | payload                                  | source        |
|-------------------|------------------------------------------|---------------|
| `recording_start` | —                                        | phone         |
| `recording_stop`  | —                                        | phone/watch   |
| `point_won`       | `{team, new_score, server}`              | watch         |
| `point_corrected` | `{rally_id, previous, corrected}`        | watch/review  |
| `server_set`      | `{team, player, server_number}`          | watch         |
| `side_switch`     | `{}`                                     | derived/watch |
| `game_end`        | `{winner_team, score}`                   | derived       |

Later versions add detection-derived events (`rally_detected`,
`bounce`, `shot`, `line_call`) with the same shape. A detection-derived
event never overwrites a human event; corrections supersede via
`superseded_by`, preserving the original as a training label.

Example detection:

```json
{
  "kind": "bounce",
  "ts": 84.37,
  "court_x": 0.62,
  "court_y": 0.31,
  "confidence": 0.91,
  "model_version": "ball-det-v3.2"
}
```

## Score as a fold

Score state is `(scores, serving_team, server_number, side)`. The score at
any timestamp `t` is the fold of all score events with `ts ≤ t`, applied
through the scoring rules for the match's `scoring_mode`. The Watch's
"correct previous point" emits a `point_corrected` event and re-folds — no
mutable score to un-corrupt, and the video overlay at any frame is always
consistent with the event log.

## Storage split

- **On device (SwiftData):** everything above, plus full-resolution video.
  The phone is fully functional offline.
- **Supabase Postgres:** mirrored structured data (entities + events) via
  background sync. Last-write-wins per event id is sufficient — events are
  append-mostly and single-user.
- **Supabase Storage:** rally clips, highlight clips, thumbnails. Full match
  video only on explicit opt-in (size/cost).

## Training-data view

The dataset for v3+ is a query, not a separate pipeline: rallies with
`source = watch_tap` slice videos into labeled segments; corrections give
hard negatives/positives (`superseded_by` chains); CVAT annotations join
against `Detection` by `recording_id + ts`. Export from the `ml/` tooling
reads straight from these tables.
