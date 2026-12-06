# DESIGN.md — Onibus Pulse (Swiss Transit / Apple Utility)

## 1. Visual Theme & Atmosphere

**Onibus Pulse** is a calm, high-clarity transit utility inspired by **Swiss railway timetables** and **Apple's iOS/macOS utility design language**. Commuters check this app while walking out the door, half-asleep, or in bright sunlight — every pixel exists to answer *"Should I run, or grab a coffee?"* in under two seconds.

- **Mood:** Crisp, light, calm, authoritative. Never noisy or promotional.
- **Density:** Generous breathing room around primary numbers (countdowns, times), compact scannable rows for route and stop lists.
- **Hierarchy:** Typography weight, scale, and tabular numerals carry hierarchy — not heavy saturated banners or drop-shadow boxes.

---

## 2. Color Palette & Semantic Roles

| Token | Hex / Value | Role |
|---|---|---|
| `--canvas` | `#F5F5F7` | Primary page background (Apple neutral light gray) |
| `--surface` | `#FFFFFF` | Elevated cards, list containers, inputs, modals |
| `--surface-subtle` | `#F2F2F7` | Secondary pill backgrounds, segmented control wells |
| `--surface-glass` | `rgba(255, 255, 255, 0.78)` | Sticky frosted-glass navigation bar |
| `--ink-primary` | `#1D1D1F` | Primary headlines, countdown numerals, route codes |
| `--ink-secondary` | `#6E6E73` | Stop names, metadata, subtitles, timestamps |
| `--ink-tertiary` | `#8E8E93` | Micro-labels, placeholders, chevron icons |
| `--border-hairline` | `rgba(0, 0, 0, 0.08)` | Default 1px card & divider borders |
| `--border-strong` | `rgba(0, 0, 0, 0.14)` | Hover & focus borders |
| `--accent` | `#0071E3` | Primary interactive blue (buttons, active tabs, links) |
| `--accent-soft` | `#EBF5FF` | Soft blue pill/badge surface |
| `--live-green` | `#1E8E3E` | Live telemetry dot, on-time status, countdown emphasis |
| `--live-green-soft` | `#E8F7EC` | On-time badge fill |
| `--delay-amber` | `#B25000` | Minor delay (1–4 min) |
| `--delay-amber-soft` | `#FFF4E5` | Minor delay badge fill |
| `--delay-red` | `#D70015` | Significant delay (5+ min), destructive actions, errors |
| `--delay-red-soft` | `#FFEBEA` | Error / heavy delay badge fill |

---

## 3. Typography Rules

- **Font Stack:** `-apple-system, BlinkMacSystemFont, "SF Pro Display", "SF Pro Text", "Inter", system-ui, sans-serif`.
- **Tabular Numerals (Mandatory):** Every time (`07:30`), countdown (`5 min`), route code (`0041`), and vehicle ID (`#2601`) MUST use `font-variant-numeric: tabular-nums` so numbers align vertically and never jitter on refresh.
- **Scale:**
  - **Hero Countdown:** `48px` (`3rem`), weight `700`, letter-spacing `-0.04em`, line-height `1`.
  - **Page Title:** `28px` (`1.75rem`), weight `700`, letter-spacing `-0.025em`.
  - **Section Title:** `13px` (`0.8125rem`), weight `600`, uppercase, letter-spacing `0.04em`, `--ink-secondary`.
  - **Card Title / Route Code:** `16px` (`1rem`), weight `600`, letter-spacing `-0.01em`.
  - **Body / Stop Name:** `15px` (`0.9375rem`), weight `500`.
  - **Metadata / Micro-label:** `13px` (`0.8125rem`), weight `500`, `--ink-secondary`.

---

## 4. Component Stylings

- **Sticky Frosted Header:** Full-width `--surface-glass` with `backdrop-filter: saturate(180%) blur(20px)`, `1px solid var(--border-hairline)` bottom border, centered `640px` max-width container. No heavy dark navy bar.
- **Segmented Pill Nav:** Compact pill bar inside the header (**Commutes** · **Ask AI**) with active white elevated pill.
- **Next-Up Live Hero Card (Home):** Pure white `#FFFFFF` card (`18px` radius, hairline border, soft elevation), top row with live pulsing emerald dot + route badge (`0041`) + commute label, center-right oversized `48px` tabular countdown (`5 min`), bottom metadata row (stop name, scheduled vs ETA, on-time/delay pill). Lazy-loaded via Turbo Frame so the home page stays instant.
- **Grouped Inset Lists (iOS Settings / Apple Maps style):** Route lists and stop timelines sit inside clean rounded `#FFFFFF` containers (`16px` radius) separated by `1px` inset hairline dividers rather than 50 separate floating shadow boxes.
- **Pills & Badges:** Fully rounded (`9999px`), soft semantic tint background with high-contrast foreground text.
- **Buttons:** Primary pill/rounded-rect (`10px` radius) in `--accent` (`#0071E3`), secondary in `--surface-subtle` with `--ink-primary` text. Touch targets at least `40px` tall.

---

## 5. Layout, Elevation & Responsive Behavior

- **Max Content Width:** `640px` centered column, `16px` horizontal padding on mobile, `24px` on desktop.
- **Spacing Scale:** `4px`, `8px`, `12px`, `16px`, `20px`, `24px`, `32px`.
- **Elevation:**
  - Resting card: `0 1px 2px rgba(0, 0, 0, 0.04), 0 0 0 1px rgba(0, 0, 0, 0.06)`.
  - Hero / Active card: `0 8px 24px rgba(0, 0, 0, 0.06), 0 0 0 1px rgba(0, 0, 0, 0.06)`.

---

## 6. Do's and Don'ts

- **Do** surface the single most actionable piece of information first (Next-Up countdown for signed-in commuters).
- **Do** use `tabular-nums` on every clock time, delay, and countdown.
- **Do** distinguish `On time`, `Delayed`, `No active buses`, and `Feed unavailable` with crisp semantic pills.
- **Don't** use heavy dark-blue header bars or loud gradients that compete with live status badges.
- **Don't** wrap every individual route row in a heavy drop-shadow card when an inset grouped list is cleaner and faster to scan.
