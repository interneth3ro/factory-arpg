# Foundation F4 — Playable world and travel

**Status.** The owner approved F4-A through F4-G and the consolidated planning readiness review for Phase 2 of Factory ARPG. F1–F3 are merged. F4 design is approved, implementation is pending, and every F4 acceptance check below is pending. Implementation requires separate owner authorization after independent review, manual merge and cleanup of this documentation PR. All Godot execution, including imports and headless fixtures, requires explicit owner authorization.

## Scope and authority

F4 gives The Reclaimer its first permanent playable world. In a fresh session the player can explore a handcrafted starting region, use a passage to visit a separate home-base zone, and return to the region. A development marker in each location makes the difference between a fresh scene instance and retained world state observable on that trip.

| Foundation requirement | F4 decision and evidence required |
| --- | --- |
| CF2–CF5, CF19–CF23 — session ownership, revisitable world and paired travel | F4-A/B/C/E/F. Start in the region, traverse both locations and arrive safely in both directions with the same player. |
| CF1, CF9–CF12 — shared combat player and exclusive input | F4-D/F. Select one eligible passage, let UI consume its input, and exercise movement and combat after arrival and in the independent arena. |
| F3-A–F3-E — authoritative state across scene lifetimes | F4-F/G. Mutate separate markers, unload and revisit each location, reject stale bindings and recover from a rejected trip with all prior state intact. |

CF1–CF31, F2-A/B, F3-A–E and the evaluated combat contracts continue to govern their respective systems. The foundation plan sets milestone boundaries. The reconciled early-game design governs future production, storage and mining roles. [Foundation architecture](CORE_GAME_FOUNDATION_ARCHITECTURE.md) · [Foundation gameplay](CORE_GAME_FOUNDATION_GAMEPLAY.md) · [F1–F10 plan](CORE_GAME_FOUNDATION_IMPLEMENTATION.md) · [Early-game progression](EARLY_GAME_GATHERING_AND_AUTOMATION.md) · [Decision log](DECISION_LOG.md#foundation-f4-decisions)

**F4 exclusions.** Reserve physical space only for later services. Disk restoration, items and backpack, functional general storage, manual mining, and complete persistence belong to F5–F9 respectively. Enemy encounters, new combat mechanics, deposit records, extraction and awards, factory construction or production, crafting, research, procedural generation, streaming, territorial expansion and finished environmental art are outside F4. Integrated factory gameplay follows the core foundation.

## Merged starting point

| Owner | Behavior on the F3 merge |
| --- | --- |
| Permanent entry | The configured main scene starts a candidate session off-tree, attaches it after initialization, and handles End Session by tearing down and freeing the session. Failed startup frees the candidate and returns control to the entry. [Project configuration](../../project.godot) · [Entry lifecycle](../../scenes/game/permanent_game_entry.gd) |
| Permanent session | One shared player and the active-location host are siblings. The session owns the HUD, the camera attached to the player, and the in-memory registry. Startup, registration and HUD controls currently depend on the concrete F1 placeholder and its marker. The session configures the player with empty target and cover lists. [Session scene](../../scenes/game/game_session_root.tscn) · [Session lifecycle](../../scenes/game/game_session_root.gd) · [Placeholder coordinator](../../scenes/game/f1_placeholder_location.gd) |
| World registry | A complete proposal is validated before new typed records and live claims are published. Distinct location scopes can hold live bindings simultaneously. Unbinding checks the instance and its ticket and retains the record. A stale instance cannot update or release its successor's binding. Snapshot adoption requires a fresh or fully unbound registry. [Registry](../../scenes/game/world_state/world_registry.gd) · [F3 contract](FOUNDATION_F3_WORLD_STATE.md) |
| Shared player and arena | The player processes physics at priority −1 with an 18-world-pixel collision radius. `reset_combat()` restores health and start position, resets aim, and clears encounter state. The directly launchable arena supplies its own HUD, targets, cover and reset. [Player scene](../../scenes/combat/shared_player.tscn) · [Player coordinator](../../scenes/combat/combat_test_player.gd) · [Arena scene](../../scenes/combat/combat_test_arena.tscn) · [F2 contracts](FOUNDATION_F2_SHARED_PLAYER.md) |

## Approved decision register

| Decision | Approved selection | Contract |
| --- | --- | --- |
| F4-A | Option B — Authored Location Catalog with Shared Location Contract | Resolve an authored identity to a candidate under session ownership. |
| F4-B | Option B — Small Interconnected Exploration Region | Build the first portion of a substantially larger explorable world. |
| F4-C | Option B — Expandable Reclamation Zone | Reserve facilities and open grounds with convenient access to routine services. |
| F4-D | Option B — Shared Targeting with Self-Contained Interactables | Select and dispatch one eligible action. Each object owns its specialized behavior. |
| F4-E | Option B — Explicit Destination and Arrival-Anchor Identities | Pair passages by authored identities and validate the player's entire arrival footprint. |
| F4-F | Option B — Prepare, Validate and Commit | Isolate the candidate and complete expected fallible checks before replacing the outgoing location. |
| F4-G | Option B — Integrated Development Diagnostics and Deterministic Fixtures | Demonstrate independent persistent records through ordinary travel. |

**Loose scene coupling is binding across all seven decisions.** Only the permanent session coordinates replacement. A location cannot load, instantiate, destroy or otherwise manage another location. Passages know destination identities. The shared player knows its movement and combat contracts and stays independent of any location. Supply dependencies explicitly, use narrow interfaces, and keep specialized behavior with its owner. Absolute paths into unrelated scenes and assumptions about their internal hierarchy violate this contract. Avoid speculative global mutable managers, generalized event buses and topology frameworks. Reconsider such infrastructure only for a demonstrated future requirement.

## F4-A — Location catalog and contract

Each playable location has one stable authored identity and an associated scene definition. The session resolves that identity through a small, explicitly authored catalog. Reject duplicate or ambiguous entries and candidates whose authored identity disagrees with their entry. The catalog holds definitions. The session registry owns mutable playthrough records. Resolution must also work with a location ID alone so F5 can restore a saved location independently of a passage.

Each location exposes identity verification, inactive candidate preparation, an explicit persistent-object registration proposal, local anchor lookup, and its local interaction targets. Its contract supports initialization, activation and explicit release of local collision, combat, interaction and binding responsibilities. The player and HUD live with the session. Filesystem discovery, dynamic generation, streaming, generalized topology management and a mutable world singleton are outside this contract.

## F4-B — Starting region

The initial Option B region is a small, permanent, handcrafted environment. Option C, Expanded Opening Territory, is the owner's long-term direction. Author interconnected routes, physical boundaries, solid obstacles, recognizable post-apocalyptic landmarks including at least one ruin, and a recognizable passage home. Leave natural connection points for future ruins, regions, exploration areas and industrial sites. Connect landmarks, resource sites and the passage through these routes so the region reads as part of the larger world.

Reserve two introductory resource sites with clear ground for future extractors, conveyors and industrial storage. F4 sites have no deposit records, mining, awards or simulation. Iron and copper are illustrative site choices subject to existing resource decisions. Use native 2D world coordinates and the evaluated player scale. Start near **2,400 × 1,800 world pixels**, a provisional traversal and camera tuning target. Simple development geometry, colors and readable labels suffice.

## F4-C — Home-base zone

Option B establishes a dedicated expandable reclamation zone, initially about **1,800 × 1,600 world pixels** (provisional). Its extent can include separate structures, facilities, connecting paths and open grounds. The owner's long-term Option C vision is a large industrial reclamation complex. F4 establishes the physical layout, traversal, collision, development labels and paired passage. Future expansion could use additional land, facilities or independently authored connected locations. The mechanism remains open.

| Reserve space for | Layout obligation |
| --- | --- |
| Arrival, departure and independent general storage | Keep routine deposit, retrieval and service access convenient from arrival as industry grows. General storage remains physically accessible and independent of production. |
| Dedicated raw-material intake, refined-material storage and component storage | Give the three production-connected roles recognizable areas distinct from general storage. |
| Integrated smelting and integrated crafting | Reserve service areas without requiring standalone conveyor-connected machines. |
| Equipment engineering, research and recovered technology | Give future services recognizable places in the zone. |
| Industrial expansion and physical manufacturing | Leave open grounds and connections for growth while keeping frequent trips short. |

Storage containers, processing interfaces, research terminals, machinery, upgrades, construction and expansion mechanics are deferred. The zone owns its layout independently of the starting region.

## F4-D — Interaction targeting and input

The focused interaction coordinator discovers candidates only in the active location. Each interactable exposes its available action and specialized eligibility. The coordinator selects a target and dispatches one activation. The interactable carries out its behavior or requests the responsible system to do so. The location owns target lifetimes, the session HUD shows the selected eligible action, and the shared player retains movement, aim, health and combat. Only the passage needs specialized gameplay behavior in F4.

1. Give focused UI first opportunity to consume input. Reject world activation for a dead player or while travel is in progress.
2. Apply the action's eligibility to both acquisition paths. Ordinary range starts at **96 world pixels** (provisional and configurable per specialized action). A passage also requires unobstructed access.
3. Prefer an eligible target directly under the cursor, even if another eligible target is closer to the player. Otherwise choose the eligible target nearest the player. Resolve equal-priority ties deterministically. Show the action that would actually receive the press.
4. Dispatch at most one action on a fresh **E** press. Ignore held input and keyboard echo. Recheck that the target belongs to the current active location before dispatch. Drop outgoing targets on replacement.

**LMB** remains the selected combat style's primary action or a future selected tool's primary action. Hovering over a passage leaves LMB with that owner. E cannot fire a weapon. Future mining may share target infrastructure but acquisition requires a directly targeted deposit in range and line of sight. Proximity fallback cannot start the laser. Keep passage, storage, mining and machine logic out of the coordinator. F4 requires no generalized commands, multi-action framework or event bus.

## F4-E — Paired passages and safe arrival

A passage has a stable local identity and declares a destination location ID and a destination-local arrival-anchor ID. The session resolves the location through the catalog. The candidate resolves its own anchor. Validate uniqueness within each authored passage or anchor namespace. Stable navigation IDs alone create no persistent records. A passage submits a request. All scene instantiation, player placement, registry operations and removal remain with their respective owners.

| Illustrative originating passage | Intended destination and anchor |
| --- | --- |
| `starting_region / to_home` | `home_base / from_region` |
| `home_base / to_region` | `starting_region / from_home` |

Author and verify both directions as a reciprocal pair. A destination may have several independently authored entrances. Each request names the intended one without special-case travel logic. Names above are examples.

An anchor is a distinct authored placement point with room for the **entire actual player collision shape** inside playable space, clear of solid geometry and with a traversable way out. Prefer a point beyond return-passage interaction range where practical. Reject missing or unsafe anchors explicitly. Never substitute an arbitrary position or unrelated location. Validate the fresh-session starting placement as well. On arrival clear residual velocity and immediately synchronize the camera. Holding E through arrival cannot request the return trip. A deliberate new press suffices without an arbitrary cooldown.

F5 can reuse catalog resolution and the same safe-placement validation using the actual saved location and player position. Restoration must work away from entrances and requires no synthetic passage or anchor. Disk I/O remains deferred.

## F4-F — Transition lifecycle

The session accepts one transition at a time. Exactly one gameplay location is active outside controlled replacement and teardown. Keep the outgoing instance and its valid bindings intact while preparing the candidate. Coordinate input callbacks, physics processing and tree changes so gameplay cannot observe a partially replaced location.

| Phase | Session responsibility |
| --- | --- |
| Request | Confirm an active session, eligible living player, fresh activation and passage belonging to the current active location. Reject stale, duplicate or reentrant requests. Gate movement, primary actions, dodge, weapon selection and interaction. Serialize End Session with completion or cancellation. |
| Prepare | Resolve the definition and instantiate an inactive candidate. Collect the full registration proposal and resolve the requested local anchor. Isolate collision, visibility, input, interaction dispatch and autonomous processing from the outgoing world. |
| Validate | Verify catalog identity and shared contract, actual player clearance and escape from the anchor, and all registration and activation prerequisites. Resolve every expected fallible check other than atomic registration here. |
| Commit | Register the complete destination proposal atomically as the final expected fallible gate. On success retire outgoing interaction and combat context, unbind and remove the old location, activate the destination and place the existing player at the validated point. The remaining operations must have no expected validation failures. |
| Resume | Reinitialize motion history, synchronize collision, camera, targeting and HUD, then release the input gate. Held ordinary movement may resume. Attacking, dodging and interacting each require a fresh press. Reacquire targets solely from the destination. |

**Registry publication boundary.** A successful F3 registration immediately publishes unseen authoritative records as well as bindings. Distinct outgoing and incoming scopes may briefly hold live bindings inside commit while only one location participates in gameplay. Freeing a registered candidate cannot undo its published records. Failed preparation or registration must publish no partial destination state. If implementation cannot guarantee this order, surface the conflict for owner review. A narrow registration preparation or rollback mechanism may then be necessary. Snapshot `decode()` requires a fresh or fully unbound registry and cannot serve as general rollback.

### Player continuity

| Preserve through ordinary travel | Retire or reinitialize on successful travel |
| --- | --- |
| Player, HUD, camera and registry runtime identities. Current and maximum HP, active combat style and aim direction until ordinary sampling updates it. Future backpack, equipment and persistent progression. | Replace position, zero residual velocity and start a fresh motion trace at arrival. Remove outgoing targets, active projectiles and location-dependent combat effects. Synchronize the camera immediately. |
| Remaining dodge recovery and unrelated gameplay cooldowns. Respect evaluated commitment and fresh-press contracts. | End active dodge movement and invulnerability, including stale trace/protection intervals. Retire active and buffered melee attacks, held primary-action ownership and pending style requests. Held LMB cannot start an attack at the destination. |

Use a narrow context-transition operation on the appropriate components. Whole-player `reset_combat()` would restore HP, position and aim. The movement FSM starts recovery at natural dodge completion and clears it on encounter reset. Reconcile interrupted dodge with that contract during implementation. Pistol interruption and reset also have different cooldown effects. Travel must not bypass recovery or grant a new combat advantage. Bring a material conflict to the owner before choosing a new combat rule. [Movement FSM](../../scenes/combat/player_movement_fsm.gd) · [Action FSM](../../scenes/combat/player_action_fsm.gd) · [Pistol firing](../../scenes/combat/pistol_firing.gd)

### Expected rejection and recovery

Reject unknown destinations, missing scenes, invalid contracts, identity mismatches, missing or unsafe anchors, invalid proposals or registration conflicts, duplicate requests, stale passages and dead-player requests. A competing request must leave the transition already in progress under its original owner's control.

On failed preparation or registration, dispose of the rejected candidate and release that request's gate. Preserve the original location, player, position, health, selected style, combat state, authoritative records and every valid binding. Show simple nonmodal feedback and expose the specific reason and relevant identities in development diagnostics. Gameplay must remain usable and the next valid request must succeed. These guarantees cover expected failures up to commitment. Arbitrary engine or programming faults after publication are outside the recovery guarantee.

## F4-G — Development diagnostics and persistence through travel

Retire the F1 placeholder from normal startup and remove **Unload/Recreate Placeholder** from the normal session. Reuse the F3 typed development counter and marker in each playable location unless a demonstrated compatibility issue requires a change. Both default to zero. The two markers may share a local object ID because their location scopes differ. **Increment Active Marker** requests a mutation through the current binding. After travel, the old record remains inspectable while unloaded and a fresh marker reads its retained value on return. A new session owns independent defaults.

In non-debug builds both markers have no presentation, active interaction or development-record registration. Production travel and future gameplay must work without them. Isolated unloaded-registry exercises may remain in the F3 fixture. [Existing counter](../../scenes/game/world_state/counter_record.gd) · [Existing marker](../../scenes/game/world_state/state_marker.gd) · [F3 acceptance fixture](../../tests/game/world_state_acceptance.gd)

Use the **F3 key** for the permanent session's world diagnostics. The session overlay starts hidden, is debug-only and nonmodal. The standalone arena retains its own combat diagnostics. Expose the following through narrow observation interfaces.

| Inspect | Required fields or action |
| --- | --- |
| Session and world | Session and player runtime IDs, player position, active location's authored and runtime IDs, active location count. |
| Travel | Current phase, completed transition count, latest outcome, last successful arrival-anchor ID, latest rejected request with relevant IDs and reason. |
| Persistence | Registry record count, live binding count, both marker identities, values and binding status, and **Increment Active Marker**. |
| Targeting | Selected interaction target, acquisition method and activation count. |

A control click belongs to the overlay and cannot also fire a weapon. Diagnostics must not mutate private fields or reach into a particular location's node hierarchy. A general console, arbitrary registry editor, teleport bypass and global development singleton are outside scope.

## Implementation review risks

These are review requirements for the future implementation. The F3 baseline has its own accepted scope.

| Risk | Evidence to seek in review |
| --- | --- |
| R1. Registration publishes records | Trace all expected failures to a point at or before atomic registration. Compare complete state and binding ownership on rejection, including previously unseen destination IDs. |
| R2. Clearance in inactive staging | Demonstrate that validation sees destination geometry and the actual player shape while staged collision cannot affect the outgoing world. Off-tree preparation alone does not establish that physics queries see the candidate. Off-tree or isolated in-tree staging is delegated. |
| R3. Player transient state | Trace scoped interruption through the player, FSMs, effects, inputs and projectile owners. Check HP, style, cooldowns, new trace and camera at arrival. |
| R4. Input and tick timing | Identify the controlled replacement boundary relative to UI, unhandled input and the player's priority −1 physics tick. No handler or tick may act against a half-replaced scene. |
| R5. Permanent-world obstacles | Verify movement and dodge against physical solids. Supply the active location's applicable solid footprints to the projectile configuration and retire outgoing footprints. Exercise muzzle and travel sweeps against obstacles under the evaluated collision rules. Body collision alone cannot establish projectile behavior. [Projectile configuration and sweeps](../../scenes/combat/pistol_projectiles.gd) |
| R6. Dodge recovery and attack commitment | Exercise travel during a dodge, during recovery and with a committed or held attack. Check for reset cooldowns or unintended advantages. Escalate material combat-rule conflicts to the owner. |
| R7. Placeholder migration | Trace normal startup, teardown, debug and non-debug paths. Retain F3 fixture coverage without making production startup or travel depend on marker records. |
| R8. Initial world scale | Have the owner evaluate traversal time, camera coverage, access to frequent services and clear ground for future resource and industrial uses at the provisional footprints. |

## Verification required of the implementation PR

### Static review

- Resolve unique catalog entries and check identity agreement and the shared contract on each authored scene. Inspect unique local passage and anchor IDs, both destination references, reciprocal pairing, safe initial placement and safe authored arrivals.
- Trace exactly one session-owned player and exactly one active gameplay location after each completed transition. Check that location scenes have no direct dependencies on each other, that the player is location-independent and that the arena still launches independently.
- Trace staging, publication, unbinding, activation and teardown in order, including rejection paths. Review exclusive input ownership, UI priority, fresh presses and invalidation of stale targets. Verify all development functionality is debug-only.
- Check the implementation against F4 exclusions, synchronize affected documentation and validate staged Godot metadata under repository policy. [Metadata policy](../GODOT_METADATA.md)

### Deterministic acceptance

Add one focused `SceneTree` fixture following the existing convention. An illustrative path is `tests/game/location_travel_acceptance.gd`. Exercise the actual authored scenes, production coordinator, player, travel lifecycle and registry. Controlled test interactables or invalid candidates can supply edge cases without distorting the playable layout or reimplementing selection and travel.

| Exercise | Required assertions |
| --- | --- |
| Authored content | Unique catalog, passage and anchor identities in their respective scopes. Each scene agrees with its catalog entry. Both directions resolve and pair reciprocally. The entire player collision shape fits at each intended anchor. Fresh startup places the player at a valid authored position. |
| Targeting and input | Eligible cursor target beats a closer candidate. Without an eligible cursor target the nearest eligible candidate wins. Repeat a tie to verify deterministic choice. Out-of-range and obstructed passage attempts cannot activate. Held E activates once, echo adds no activation, and UI-consumed input stays with UI. Dead players and stale outgoing targets cannot initiate travel. |
| Successful travel | Travel region → home → region repeatedly. Check each exact destination ID and anchor, one active location, old bindings released and old location destroyed. Compare player, HUD, camera and registry runtime identities, HP and active style. Verify arrival velocity and motion trace, retired transients, preserved remaining dodge recovery, and a fresh primary press before another attack. |
| Persistence | Mutate the region record through its current binding. Check it while unloaded, set the home marker to a different value, and verify fresh markers restore their respective values over repeated trips. Attempt stale mutation and unbind against a replacement. A fresh session starts both independent records at zero. |
| Rejection and teardown | Exercise invalid destinations, missing/invalid and obstructed arrivals, and a registration conflict including a prospective new record. Deliver duplicate and stale passage requests. Compare complete authoritative snapshots, relevant runtime identities, player position/combat state and binding ownership before and after expected rejection. Verify no partial records, leaked bindings or surviving candidate, then complete valid travel and safe teardown. |

Retain all four existing deterministic groups. Adapt the placeholder-specific F3 lifecycle exercises while keeping identity, atomic registration, serialization, stale-binding and failure-isolation assertions, including unloaded-registry coverage. The new fixture supplements all four. Engine execution requires separate authorization. [Player contact](../../tests/combat/player_contact_acceptance.gd) · [Weapon feedback](../../tests/combat/weapon_feedback_acceptance.gd) · [Pistol](../../tests/combat/pistol_acceptance.gd) · [World state](../../tests/game/world_state_acceptance.gd)

### Owner runtime acceptance

All 21 checks await implementation and an authorized owner run in Godot 4.7.2. Record the tested revision, results and exceptions. Use fixtures for intentionally invalid destinations, unsafe placement and conflicting proposals. Keep broken passages and debug consoles out of the playable world.

1. Start a fresh session. Confirm the starting region loads with one player at a usable position.
2. Explore the interconnected routes, recognizable ruin and two reserved resource sites. Check camera coverage and space for future equipment.
3. Move and dodge against boundaries and solid obstacles. Verify they constrain both actions.
4. Approach and point at a passage. Verify the contextual prompt identifies the eligible action.
5. Try E out of range and with access obstructed. Verify neither attempt travels.
6. Open world diagnostics with F3, note session and player IDs, and increment the region marker.
7. Use the passage home. Verify the intended safe arrival anchor, immediate camera update and room to move away.
8. Compare player ID, HP and active combat style with the values before travel.
9. Explore the home-base service areas, open grounds and industrial expansion space. Judge travel distances from arrival to routine services.
10. Increment the home marker to a value different from the region marker.
11. Use the return passage. Verify the paired region arrival anchor.
12. Inspect the region's restored marker value and the retained, unbound home record.
13. Repeat the round trip and verify that both independent values persist.
14. Compare IDs and counts across visits. Expect fresh location instances, one active location and the same session and player.
15. Hold E through a trip. Expect no automatic return, then verify a new press can activate an eligible passage.
16. Hold LMB through travel. Expect no destination attack until release and a fresh press.
17. After arrival exercise movement, aim, dodge and attacks. Verify applicable obstacle and projectile collision.
18. Click the development controls. Verify the intended action occurs without firing a weapon.
19. End the session. Verify clean teardown and return to the permanent entry.
20. Start again, visit both locations and verify independent authored zero defaults.
21. Launch the standalone arena directly and exercise its independent combat and diagnostics.

## Regression obligations and later milestones

| Preserve | F4 obligation |
| --- | --- |
| F1 — entry and session lifetime | Preserve explicit startup, ownership, failure cleanup, teardown and independent fresh sessions. The authored starting region takes the placeholder's place. |
| F2-A/B — shared player and context-owned HUD | Preserve evaluated movement, aiming, dodge, health, combat input and all four styles. Both contexts own their HUDs. The arena must work without a permanent session, catalog, world registry or save. |
| F3-A–E — world-state contracts | Retain typed records under the central session registry, location-scoped persistent IDs, explicit location-managed registration, versioned envelopes and independently versioned typed records. Evolve the visible development-only marker demonstration into actual travel while preserving stale-binding and serialization guarantees. |

Do not reopen accepted F1–F3 or evaluated combat decisions without a demonstrated conflict and owner approval.

| Later milestone | Compatibility established by the F4 design |
| --- | --- |
| F5 — early saving and restoration | Resolve the actual saved location and validate its saved position independently of entrances. |
| F6 — items and backpack | The surviving player gives carried inventory the appropriate session lifetime. |
| F7 — physical general storage | Reserved home-base space and shared interaction support container access. Persistent contents can survive unloading independently of production stores. |
| F8 — manual mining | Reserved sites can receive future deposits. Direct-cursor, range and line-of-sight checks govern acquisition. Persistent deposit identities retain interrupted progress. |
| F9 — complete persistence | Stable identities, coherent completed transitions and independent sessions support future autosaves and playthrough slots. |
| F10 — foundation acceptance | Use the playable world and deterministic fixtures as an integrated regression environment. |

Independent locations and scene-independent records leave room for larger regions, reclaimed infrastructure, industrial territory and eventual unloaded factory simulation. Background simulation, dungeon assimilation, territorial expansion and advanced logistics remain later design or implementation work.

## Delegation and tuning

The binding contracts above leave the Godot catalog resource format and representation, class and method names, signatures, scene hierarchy, location contract representation, target discovery and deterministic tie-break algorithm to implementation. World geometry, route and landmark placement, collision validation, staging and the controlled execution boundary, diagnostic presentation and fixture organization are also delegated. Preserve the evaluated player scale.

The region and base footprints and ordinary interaction range are provisional. Exact anchor offsets, camera coverage and traversal tuning are likewise provisional. Location, passage and anchor names and fixture path are illustrative. The extent of the larger opening territory, the base expansion mechanism and later gameplay remain deferred. Refer material architectural conflicts to the owner before changing an approved contract.
