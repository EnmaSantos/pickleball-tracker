# pickleball-tracker

A SwingVision-style app for pickleball: record a match from behind the court,
control it from an Apple Watch, and get a trimmed video with score overlay,
stats, and — version by version — player tracking, ball tracking, shot
classification, and automatic scoring.

## Docs

- [Architecture](docs/ARCHITECTURE.md) — components, vision pipeline, court
  coordinates, key decisions
- [Roadmap](docs/ROADMAP.md) — v1 (smart manual tracker) through v5
  (auto-scoring and line calls), each shippable on its own
- [Data model](docs/DATA_MODEL.md) — event-sourced match timeline and
  normalized court coordinates

## First milestone

Record a pickleball match, mark each point from the Apple Watch, and
automatically produce a trimmed video with a scoreboard and match
statistics. No computer vision required — and every Watch tap becomes
labeled training data for the versions that need it.

## Planned layout

```
docs/       architecture, roadmap, data model
ios/        Xcode project: iPhone + Watch targets
web/        React dashboard (Vite + TypeScript + Tailwind)
backend/    Supabase config and migrations
ml/         Python worker, training, notebooks, annotation tooling
```
