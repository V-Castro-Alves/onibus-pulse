## 🗺️ Project Roadmap

**Onibus Pulse** turns bus tracking from a *passive* lookup into a *proactive* commute companion: instead of opening `onibus.info` every day to check the same bus at the same stop, you pin your regular bus, stop, and target time window so the app watches the right pass for you and notifies you when it is approaching or delayed.

---

### ✅ Phase 1 — Pinned Commutes & Time Windows *(Implemented)*

- [x] **📌 Pin Bus, Stop & Target Time (`CommuteWatch`)**
  - Pin any route, direction, and stop directly from the live ETA screen with a custom label (e.g., *"Going to College"*), target time (e.g., `07:30`), days of week, watch window (`±` minutes), and alert lead time.
  - One-tap access to pinned commutes at the top of the home screen with Pause/Resume, Edit, and Remove controls.
  - Time-window matching logic (`CommuteWatch#active_at?` and `#matching_eta`) to isolate the specific daily pass close to your target time.

---

### 🎯 Phase 2 — Proactive Web Push Notifications *(Up Next)*

- [ ] **🔔 PWA Web Push Subscriptions**
  - Enable the Rails 8 PWA manifest and service worker (`app/views/pwa/`) with VAPID Web Push subscriptions (`web-push` gem) so riders can receive native phone and desktop notifications without an app store install.
- [ ] **⏱️ Solid Queue Commute Monitor Job**
  - Recurring background job checking active `CommuteWatch` windows every minute via `OnibusPulse::TransitService#stop_etas`.
  - Sends deduplicated notifications when the target bus enters the alert threshold (`notify_before_minutes`) or experiences a significant delay change.

---

### 🚀 Phase 3 — Natural-Language AI Layer (RubyLLM) *(Planned)*

- [ ] **💬 RubyLLM Transit Assistant**
  - Add `RubyLLM::Tool` classes backed by `OnibusPulse::TransitService` and `CommuteWatch` so riders can ask natural-language questions (*"Should I leave for college now?"*, *"Pin line 0041 at Rua Blumenau 675 on weekdays around 07:30"*).
