# Sync — Frontend & Backend Task Breakdown

**App Name:** Sync  
**Hackathon Track:** `01 Here, Together` (*Many phones, one shared experience in the same place*)  
**Workspace:** `c:/Users/Govardhan/keynote`  
**Packages:**
- **Backend:** `keynote_server/` (Serverpod 4, PostgreSQL, `.spy.yaml` models, RPC endpoints, Serverpod streams)
- **Generated Client:** `keynote_client/` (auto-generated type-safe Dart client — **never hand-edit**)
- **Frontend:** `keynote_flutter/` (Flutter Web + Mobile, Riverpod state management)

> **Workflow Rule (Per Feature):**  
> 1. Define/update `.spy.yaml` models in `keynote_server/lib/src/models/`  
> 2. Run `create_migration` & `apply_migrations` (via Serverpod MCP)  
> 3. Implement/update endpoints & streams in `keynote_server/lib/src/endpoints/` with server-side authorization  
> 4. Regenerate `keynote_client` (`serverpod generate` / automatic via runner)  
> 5. Build Riverpod providers (`loading`, `data`, `error`) + Flutter UI in `keynote_flutter/`  
> 6. Run `dart analyze`, `dart format`, `dart test`, and verify on 2+ devices/browsers

---

## Architecture Overview

```text
Attendee Phone / Browser ──┐
                           ├──► keynote_client (generated) ──► keynote_server (Endpoints & Streams) ──► PostgreSQL
Host Laptop (Web + Speaker)┘
```

- **Auth & Roles (Frictionless):**
  - **Host:** Receives a server-generated `hostToken` on room creation. Every host mutation (`switchScene`, `startRoom`, `endRoom`, `createPoll`, `approveSpeaker`, `endSpeaker`) validates `hostToken` against the `Room` row in PostgreSQL.
  - **Attendee:** Joins with a 4-digit code (or QR) + nickname (no heavy account sign-up). Receives a `sessionToken` tied to their `Participant` row.
- **Zero-Hardware Audio Bridge:** Only the **host laptop** (running Flutter Web) is connected to the venue AUX/Bluetooth speaker. Attendees never pair with the speaker.

---

## Phase 1: Room Creation & Frictionless Join

### Backend (`keynote_server`)
- [ ] **Models (`.spy.yaml`)**
  - `room.spy.yaml` (`table: rooms`):
    - `joinCode`: `String` (4-digit unique active code, indexed)
    - `title`: `String`
    - `state`: `String` (`waiting` | `live` | `ended`)
    - `hostToken`: `String` (secret token returned only to host on creation; never broadcast to attendees)
    - `activeSceneId`: `int?`
    - `createdAt`: `DateTime`
    - `endedAt`: `DateTime?`
  - `participant.spy.yaml` (`table: participants`):
    - `roomId`: `int` (relation to `rooms`)
    - `nickname`: `String`
    - `sessionToken`: `String`
    - `role`: `String` (`host` | `attendee`)
    - `joinedAt`: `DateTime`
  - `room_join_result.spy.yaml` (DTO, non-table):
    - `roomId`: `int`, `joinCode`: `String`, `title`: `String`, `state`: `String`, `sessionToken`: `String`, `hostToken`: `String?` (only populated on create), `participantCount`: `int`
- [ ] **Database Migration**
  - Generate and apply initial migration for `rooms` and `participants`.
- [ ] **Endpoints (`room_endpoint.dart`)**
  - `createRoom(Session session, String title, String hostNickname)`:
    - Generates collision-free 4-digit `joinCode` and cryptographic `hostToken` + `sessionToken`.
    - Inserts `Room` (`state: 'waiting'`) and host `Participant`.
    - Returns `RoomJoinResult` (with `hostToken`).
  - `joinRoom(Session session, String joinCode, String nickname)`:
    - Validates `joinCode` exists and `state != 'ended'`.
    - Inserts attendee `Participant` with `sessionToken`.
    - Broadcasts updated participant count on the room stream.
    - Returns `RoomJoinResult` (without `hostToken`).
  - `getRoomState(Session session, int roomId, String sessionToken)`:
    - Validates `sessionToken` belongs to `roomId`.
    - Returns sanitized room snapshot for late joiners / reconnects.
- [ ] **Unit/Integration Tests (`keynote_server/test/`)**
  - Test room creation, valid join, invalid code rejection, ended room rejection, and `hostToken` non-leakage.

### Frontend (`keynote_flutter`)
- [ ] **Dependencies (`pubspec.yaml`)**
  - Add `flutter_riverpod` for state management.
  - Add `qr_flutter` for host QR code display and `mobile_scanner` (with manual 4-digit fallback for web/desktop) for attendee QR scanning.
- [ ] **Core & Providers (`lib/core/`, `lib/providers/`)**
  - `session_provider.dart`: Holds `roomId`, `joinCode`, `sessionToken`, `hostToken` (nullable), `role`, and `nickname`.
  - `room_controller_provider.dart`: AsyncNotifier handling `createRoom` and `joinRoom` with explicit `loading`, `data`, and `error` states.
- [ ] **Screens & Widgets (`lib/features/`)**
  - **Landing Screen (`Sync`):** Two clear primary actions — **Host a Room** and **Join with Code**.
  - **Host Create Screen:** Room title + host nickname input → creates room → displays large **4-digit join code**, **QR code** (encoding join URL/code), live participant counter, and **Start Room** button.
  - **Attendee Join Screen:** 4-digit code input (or QR scan button) + nickname input → joins room → enters Waiting Room / Active Scene view.

### Phase 1 Acceptance Criteria
- Host creates a room on laptop and sees a 4-digit code + QR code.
- Attendee joins from a second device/browser using the code + nickname; host sees participant count increment.

---

## Phase 2: Host-Controlled Scene Switcher & Live Sync

### Backend (`keynote_server`)
- [ ] **Models (`.spy.yaml`)**
  - `scene.spy.yaml` (`table: scenes`):
    - `roomId`: `int`
    - `type`: `String` (`welcome` | `schedule` | `alert` | `poll` | `qa`)
    - `title`: `String`
    - `body`: `String` (directions, Wi-Fi info, schedule, or urgent alert message)
    - `sortOrder`: `int`
  - `room_event.spy.yaml` (streamed DTO):
    - `type`: `String` (`stateChanged` | `sceneChanged` | `participantCount` | `alertPushed` | `pollUpdated` | `micQueueUpdated` | `roomEnded`)
    - `roomState`: `String`
    - `activeScene`: `Scene?`
    - `participantCount`: `int?`
    - `payloadJson`: `String?`
- [ ] **Database Migration**
  - Add `scenes` table and link `rooms.activeSceneId`.
- [ ] **Endpoints & Streaming (`room_endpoint.dart`)**
  - `upsertScene(Session session, int roomId, String hostToken, Scene scene)`: Validates `hostToken`, saves scene to PostgreSQL.
  - `startRoom(Session session, int roomId, String hostToken, int initialSceneId)`: Sets `state = 'live'` and `activeSceneId`, persists to DB, posts stream event.
  - `switchScene(Session session, int roomId, String hostToken, int sceneId)`: Validates `hostToken`, updates `rooms.activeSceneId` in PostgreSQL, broadcasts `RoomEvent(type: 'sceneChanged', activeScene: scene)` to all room subscribers.
  - `pushUrgentAlert(Session session, int roomId, String hostToken, String message)`: Broadcasts high-priority alert banner across all connected clients.
  - `watchRoom(Session session, int roomId, String sessionToken)` (Serverpod streaming method):
    - Validates `sessionToken`.
    - Immediately yields current room + `activeScene` snapshot from PostgreSQL (for late joiners).
    - Streams all subsequent `RoomEvent` updates in real time (<1s) using Serverpod session messaging (`session.messages`).

### Frontend (`keynote_flutter`)
- [ ] **Providers**
  - `room_stream_provider.dart`: Subscribes to `client.room.watchRoom(...)`, handles reconnects automatically, and exposes current `RoomState` + `activeScene` + `urgentAlert`.
- [ ] **Host Dashboard (`lib/features/host/`)**
  - **Scene Switcher Deck:** Pre-populated default scenes (*Welcome & Directions*, *Schedule & Wi-Fi*, *Live Poll*, *Q&A Floor*) + ability to edit text or add a custom scene.
  - **One-Tap Switch:** Tapping a scene highlights it as **LIVE** and pushes it to all attendees immediately.
  - **Quick Alert Bar:** Input + **Send Urgent Alert** button that overlays a dismissible/timed banner on all attendee phones.
- [ ] **Attendee Live View (`lib/features/attendee/`)**
  - Renders the exact view matching `activeScene.type` (`welcome`, `schedule`, `alert`, `poll`, `qa`) with zero tabs or manual refresh.
  - Displays a top **Urgent Alert Banner** whenever the host pushes an alert.
  - Late joiners immediately render the current active scene without seeing Scene 1.

### Phase 2 Acceptance Criteria
- Host taps a scene on laptop → attendee browser/phone switches to that scene in under 1 second.
- A brand-new attendee joining mid-session lands directly on the currently active scene.

---

## Phase 3: Live Polls & Quick Feedback

### Backend (`keynote_server`)
- [ ] **Models (`.spy.yaml`)**
  - `poll.spy.yaml` (`table: polls`):
    - `roomId`: `int`
    - `question`: `String`
    - `optionsJson`: `String` (JSON list of option strings, e.g., `["Yes", "No"]` or 2–4 choices)
    - `isOpen`: `bool`
    - `createdAt`: `DateTime`
  - `poll_vote.spy.yaml` (`table: poll_votes`):
    - `pollId`: `int`
    - `participantId`: `int`
    - `optionIndex`: `int`
    - Unique index on `(pollId, participantId)` to enforce one vote per participant (or allow vote change cleanly).
  - `poll_summary.spy.yaml` (DTO):
    - `poll`: `Poll`, `counts`: `List<int>`, `totalVotes`: `int`, `myVoteIndex`: `int?`
- [ ] **Database Migration**
  - Add `polls` and `poll_votes` tables.
- [ ] **Endpoints (`poll_endpoint.dart`)**
  - `createPoll(Session session, int roomId, String hostToken, String question, List<String> options)`: Validates `hostToken`, creates poll, optionally switches active scene to `poll`, broadcasts `pollUpdated`.
  - `submitVote(Session session, int pollId, String sessionToken, int optionIndex)`: Validates `sessionToken` and `poll.isOpen`, upserts `PollVote` in PostgreSQL, computes new tally, and broadcasts `pollUpdated` on the room stream.
  - `getActivePoll(Session session, int roomId, String sessionToken)`: Returns current `PollSummary` for late joiners.
  - `closePoll(Session session, int pollId, String hostToken)`: Locks voting and broadcasts final tally.

### Frontend (`keynote_flutter`)
- [ ] **Providers**
  - `poll_provider.dart`: Tracks active `PollSummary`, optimistic/loading state on vote tap, and live count updates from `RoomEvent`.
- [ ] **Host UI**
  - Quick Poll creator (presets like *Yes / No*, *1–5 Rating*, or custom 2–4 options) + **Launch Poll** / **Close Poll** buttons.
  - Live animated bar chart of vote counts and total responses.
- [ ] **Attendee UI**
  - Single-tap option cards when `activeScene.type == 'poll'`.
  - After voting (or if poll is closed), immediately shows live percentage bars updating in real time as others vote.

### Phase 3 Acceptance Criteria
- Host launches a poll → attendees vote with one tap → live results update across all screens in real time.

---

## Phase 4: One-to-One Moderated Voice Queue ("Throw the Mic")

### Backend (`keynote_server`)
- [ ] **Models (`.spy.yaml`)**
  - `mic_request.spy.yaml` (`table: mic_requests`):
    - `roomId`: `int`
    - `participantId`: `int`
    - `nickname`: `String`
    - `topic`: `String?` (optional short question label)
    - `status`: `String` (`pending` | `approved` | `speaking` | `done` | `dismissed`)
    - `createdAt`: `DateTime`
  - `voice_chunk.spy.yaml` (streamed DTO):
    - `roomId`: `int`
    - `micRequestId`: `int`
    - `senderNickname`: `String`
    - `audioBytes`: `ByteData` (short push-to-talk audio clip/chunk, e.g., AAC/WAV/Opus)
    - `mimeType`: `String`
    - `isFinal`: `bool`
- [ ] **Database Migration**
  - Add `mic_requests` table.
- [ ] **Endpoints & Streaming (`mic_endpoint.dart`)**
  - `requestMic(Session session, int roomId, String sessionToken, String? topic)`: Validates `sessionToken`, prevents duplicate `pending`/`approved` requests from the same participant, inserts `MicRequest`, broadcasts `micQueueUpdated`.
  - `cancelMicRequest(Session session, int roomId, String sessionToken)`: Allows attendee to leave queue.
  - `approveSpeaker(Session session, int roomId, String hostToken, int micRequestId)`: Validates `hostToken`. **Floor Lock:** Automatically marks any currently `approved`/`speaking` request as `done`, sets the target request to `approved`, and broadcasts `micQueueUpdated` (so only 1 attendee has the mic at a time).
  - `endSpeaker(Session session, int roomId, String hostToken, int micRequestId)`: Marks speaker `done` and broadcasts queue update.
  - `sendVoiceBurst(Session session, int roomId, String sessionToken, ByteData audioBytes, String mimeType)`:
    - Verifies `sessionToken` belongs to the **currently `approved`/`speaking` `MicRequest`** (server-side floor enforcement!).
    - Streams `VoiceChunk` directly to the host's active `watchHostAudio` stream (or stores temporarily in Serverpod file storage if playback/recap needs it).
  - `watchHostAudio(Session session, int roomId, String hostToken)`: Dedicated Serverpod stream for the host laptop to receive incoming `VoiceChunk` payloads from the approved attendee.

### Frontend (`keynote_flutter`)
- [ ] **Dependencies (`pubspec.yaml`)**
  - Add lightweight cross-platform audio recording & playback packages (e.g., `record` for mic capture on mobile/web + `audioplayers` or `just_audio` for playback on the host's Flutter Web browser).
- [ ] **Providers**
  - `mic_queue_provider.dart`: Tracks queue list, current speaker, and current user's queue status (`idle`, `queued`, `approved`, `speaking`).
  - `host_audio_player_provider.dart`: Listens to `watchHostAudio` on the host laptop, queues/plays incoming `VoiceChunk` audio out of the room speaker, and displays a visual "Speaking Now" waveform/indicator.
- [ ] **Attendee Q&A UI**
  - **Request Mic** button (+ optional 1-line topic) with clear microphone permission explanation before prompting OS permission.
  - When `approved`: Shows a prominent **Hold to Talk (Push-to-Talk)** button (and tap-to-send fallback) with recording timer & visual feedback.
- [ ] **Host Q&A Moderation UI**
  - Live queue list showing attendee nicknames + topics.
  - **Approve / Throw Mic** button (1 click locks floor to that speaker) and **Cut Mic / Next** button.
  - Visual audio indicator confirming audio received and playing through the host's speaker.

### Phase 4 Acceptance Criteria
- Attendee taps **Request Mic** → Host taps **Approve** → Attendee holds **Push-to-Talk** → Host's laptop plays the attendee's voice out of the connected speaker, with only 1 approved speaker allowed at a time.

---

## Phase 5: Clean Room Teardown & Session Recap

### Backend (`keynote_server`)
- [ ] **Models (`.spy.yaml`)**
  - `room_summary.spy.yaml` (DTO):
    - `roomTitle`: `String`
    - `totalParticipants`: `int`
    - `polls`: `List<PollSummary>`
    - `questionsAnswered`: `List<MicRequest>`
    - `endedAt`: `DateTime`
- [ ] **Endpoints (`room_endpoint.dart`)**
  - `endRoom(Session session, int roomId, String hostToken)`:
    - Validates `hostToken`.
    - Updates `Room.state = 'ended'` and `endedAt = DateTime.now().toUtc()`.
    - Closes any open polls.
    - Broadcasts `RoomEvent(type: 'roomEnded')` to all connected clients.
  - `getRoomSummary(Session session, int roomId, String sessionToken)`:
    - Returns `RoomSummary` with final poll tallies and Q&A speaker history.

### Frontend (`keynote_flutter`)
- [ ] **Host UI**
  - **End Session** confirmation dialog → calls `endRoom` → transitions host to Recap Screen.
- [ ] **Attendee UI**
  - Automatically transitions to a clean **Session Ended** summary screen showing final poll results and Q&A recap, with a **Leave / Join Another Room** button.

### Phase 5 Acceptance Criteria
- Host taps **End Session** → all connected phones immediately transition to the summary screen; new join attempts with the old 4-digit code are rejected.

---

## Phase 6: Experimental Features (Optional — Only After MVP Is Demo-Ready)

1. **Auto-Captioning & Live Transcript (Accessibility)**
   - **Backend:** Pass incoming `VoiceChunk` bytes on the Serverpod backend to a server-side Speech-to-Text API (e.g., Gnani voice platform; store API key in Serverpod Cloud secrets via `serverpod cloud password set`, **never** in code/Git) and stream caption text in `RoomEvent`.
   - **Frontend:** Display live scrolling Q&A captions on the host and attendee Q&A screens.
2. **Local-Language Live Translation**
   - **Backend:** Translate host-pushed scene text, urgent alerts, and Q&A captions server-side before streaming per participant's chosen language.
   - **Frontend:** Language selector chip (e.g., English, Telugu, Hindi) on attendee join.
3. **Acoustic "Sound-Key" Join (Quiet-Room Shortcut)**
   - **Frontend:** Host laptop plays a short dual-tone chime; mobile client listens via mic FFT to prompt *"Join Room ####?"* with QR/code as fallback.
4. **Low-Latency Chunked Voice Streaming**
   - **Backend + Frontend:** Upgrade from push-to-talk clips to ~250–500 ms streamed PCM/Opus frames over Serverpod streams if room echo/latency tests well.
5. **Proof-of-Presence Check-In**
   - **Backend + Frontend:** Rotate check-in token on host screen every 30s and validate timestamp in PostgreSQL.

---

## Phase 7: Serverpod Cloud Deployment & 3-Minute Demo Prep

- [ ] **Pre-Deploy Verification**
  - Run `dart analyze`, `dart format`, and `dart test` in `keynote_server`.
  - Verify `keynote_server/config/passwords.yaml` and any API keys are **not** tracked in Git.
  - Test the full Host + Attendee flow locally across 2+ windows/devices.
- [ ] **Deploy to Serverpod Cloud (Mandatory for Hackathon)**
  - `serverpod cloud auth login`
  - `serverpod cloud launch` (enable PostgreSQL database, set project ID)
  - Set any experimental API secrets: `serverpod cloud password set <SECRET_NAME>`
  - `serverpod cloud deploy`
  - Update `keynote_flutter/assets/config.json` `apiUrl` to `https://<PROJECT-ID>.api.serverpod.space/` for mobile/desktop builds.
- [ ] **Live Smoke Test (Private Browser + Phone)**
  - Open `https://<PROJECT-ID>.serverpod.space/` in an incognito window + on a phone.
  - Walk through the 3-minute demo script:
    1. Host creates room → Attendee scans QR / enters 4-digit code.
    2. Host switches scene (*Welcome* → *Urgent Alert* → *Live Poll*) → instant sync (<1s) on phone.
    3. Attendee votes → live poll tally updates.
    4. Attendee taps **Request Mic** → Host approves → Attendee speaks → audio plays out of host laptop speaker.
    5. Host ends room → clean recap screen appears on all devices.
