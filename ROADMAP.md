## 🗺️ Project Roadmap

**Onibus Pulse** turns bus tracking from a *passive* lookup into a *proactive* commute companion: instead of opening `onibus.info` every day to check the same bus at the same stop, you pin your regular bus, stop, and target time window so the app watches the right pass for you and notifies you when it is approaching or delayed.

---

### ✅ Phase 1 — Pinned Commutes & Time Windows *(Implemented)*

- [x] **📌 Pin Bus, Stop & Target Time (`CommuteWatch`)**
  - Pin any route, direction, and stop directly from the live ETA screen with a custom label (e.g., *"Going to College"*), target time (e.g., `07:30`), days of week, watch window (`±` minutes), and alert lead time.
  - One-tap access to pinned commutes at the top of the home screen with Pause/Resume, Edit, and Remove controls.
  - Time-window matching logic (`CommuteWatch#active_at?` and `#matching_eta`) to isolate the specific daily pass close to your target time.

---

### ✅ Phase 2 — Proactive Web Push Notifications *(Implemented)*

- [x] **🔔 PWA Web Push Subscriptions**
  - Enabled the Rails 8 PWA manifest (`/manifest.json`) and service worker (`/service-worker`) with `web-push` VAPID support (`PushSubscription`, `PushSubscriptionsController`, `push_notifications_controller.js`, and `bin/rails web_push:generate_keys`).
  - One-tap **Enable / Test / Disable** alerts banner on the home screen; tapping a notification opens directly to the bus stop's live ETA view.
- [x] **⏱️ Solid Queue Commute Monitor Job**
  - `CheckCommuteWatchesJob` scheduled every minute via `config/recurring.yml`.
  - Evaluates active `CommuteWatch` windows via `OnibusPulse::TransitService#stop_etas`, sends deduplicated Web Push alerts when the matched bus enters `notify_before_minutes`, and re-alerts if the delay shifts by 3+ minutes.

---

### ✅ Phase 3 — Natural-Language AI Layer (RubyLLM) *(Implemented)*

- [x] **💬 RubyLLM Transit Assistant (`/assistant`)**
  - Built 8 `RubyLLM::Tool` classes (`SearchRoutesTool`, `GetRouteDirectionsTool`, `GetShapeStopsTool`, `GetStopEtasTool`, `ListCommuteWatchesTool`, `PinCommuteWatchTool`, `UpdateCommuteWatchTool`, `DeleteCommuteWatchTool`) backed by `OnibusPulse::TransitService` and `CommuteWatch`.
  - Supports OpenAI (`OPENAI_API_KEY`), Anthropic (`ANTHROPIC_API_KEY`), and Google Gemini (`GEMINI_API_KEY`) with optional `LLM_MODEL` override.
  - Hotwire Turbo Stream chat UI at `/assistant` with persistent conversation history (`AssistantMessage`) and starter prompts.

---

### 🚧 Phase 4 — Production Readiness & Polish *(In Progress)*

- [x] **🔧 Pre-Deploy Local Verification & Production Docker Readiness**
  - Local Web Push / Solid Queue status and manual watch-check rake tasks (`web_push:status`, `web_push:check_watches`).
  - Optional Cloudflare Quick Tunnel profile (`docker compose --profile tunnel up`) for HTTPS mobile PWA/Web Push testing without deploying.
  - Production SQLite + Solid Cache / Solid Queue / Solid Cable configuration and local `docker-compose.prod.yml` smoke test.
  - Conversational commute management (`UpdateCommuteWatchTool` and `DeleteCommuteWatchTool`) in `/assistant`.
- [ ] **🚀 Production Deployment & Real-Device Pilot**
  - Host over HTTPS (e.g., Kamal 2 on a low-cost VPS or Oracle Cloud Always Free) and run a multi-day live commute pilot.
- [ ] **✨ Streaming Assistant & Account Lifecycle**
  - Stream AI replies via Turbo Streams / Solid Cable and add password reset / account management flows.
