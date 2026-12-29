# Development roadmap / implementation status

## Phase 0 — Concept and technical prototype (archived v0.0.1)
- [x] Owner requirements and original art direction.
- [x] Rojo hierarchy, server-owned rule module, resource mining, weighted gacha, temporary duration, mitigation, planet XP.
- [x] Victory vs collision and same-server next-round rules.
- [x] Voxel damage display, approaching world positions, rough HUD, raid teleport placeholder.
- [x] Deterministic Lua 5.4 rule tests.
- [ ] Roblox Studio build / actual game runtime validation (requires Studio/Rojo).
- [ ] Actual rendered missile/flight combat, physics spherical gravity, breakaway physics, server matchmaking, persistence.

## Phase 1 — Planetary Warfare (1v1, Phase 1-A in playtesting)
[Detailed Phase 1 implementation design](PHASE_1_PLANETARY_WARFARE.md), [v0.1.4 flight and visual polish](PHASE_1A_V0_1_4.md).
- P1-A (v0.1.4, owner Studio feedback received; polish and regression testing remain) includes native avatar walking on both meadows, mountain boundaries, free flight, gravity switching, timed approach and a shared safe region. v0.1.4 adds camera surface clearance, smooth look-directed flight, avatar pose and automatic surface landing.
- P1-A follow-up (proposed v0.1.5): [owner feedback and acceptance criteria](PHASE_1A_V0_1_5_BACKLOG.md). Fix missing planet geometry, preserve landing momentum, adjust night/space sky and confident flight pose, and improve planet materials.
- P1-B (next gameplay milestone, proposed v0.2.x): three resources, manual/automated mining, energy, free building and upgrades, player/planet XP.
- P1-C: actual fictional projectiles, shield/AA/electric defense, controllable fighter, temporary power gacha, impact-located terrain and facility destruction.
- P1-D: 600s 1v1, victory/collision, in-session continuation and HUD, server-side validation, Studio 2-client tests/performance measurements.
- The previous src tree and default.project.json remain intact. Sources and builds through v0.1.4 are preserved. Build v0.1.4 with phase1a4/tools/build.py and phase1a4.project.json.

## Phase 2 — Competitive continuation
- Universe/planet durable IDs, DataStores with atomic progression.
- Matchmaking queue by level with bounded widening; reserved servers; prevent duplicated rounds and reward replay.
- Winner persistence, repair economy, defeat/rejoin rules, offline protection, per-round contribution.
- Rank and season system separate from persistent progression.
- Server-side authoritative costs, probability display, exploit resistance, rate limits and integration tests.

## Phase 3 — Launch polish
- Replace blockout with art-directed original 3D assets and effects. Design UI responsive to desktop/tablet/mobile.
- Tutorial, accessibility, settings, sound and quality controls.
- Session recovery, player reporting, moderation, live metrics, rollback and load testing.

## Archived Phase 0 prototype limitations
- Standard upright Roblox gravity; surface hubs approximated as flat pads on voxel spheres.
- Damage removes rendered chunks in a deterministic order; no hit-located craters, physical debris or destructible buildings yet.
- Attack is an abstract, server-approved damage action without actual projectile; defense mitigates it numerically.
- Raid is a teleport prototype; it is not the intended flight implementation.
- Resources one crystal currency, no persistent inventory/save/account progression.
- Identical two teams inside one server; repeat opponent is mocked and does not contain matchmaking across servers.
- Final art and all balance values remain open to owner feedback.
