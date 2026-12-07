import { Controller } from "@hotwired/stimulus"

const STORAGE_KEY = "onibus-pulse-theme"

export default class extends Controller {
  static targets = ["option", "toggleIconSun", "toggleIconMoon"]

  connect() {
    this.mediaQuery = window.matchMedia("(prefers-color-scheme: dark)")
    this.handleSystemChange = () => {
      if (this.preference() === "system") {
        this.apply("system")
      }
    }
    this.mediaQuery.addEventListener("change", this.handleSystemChange)
    this.apply(this.preference())
  }

  disconnect() {
    if (this.mediaQuery && this.handleSystemChange) {
      this.mediaQuery.removeEventListener("change", this.handleSystemChange)
    }
  }

  select(event) {
    const mode = event.currentTarget.dataset.themeMode
    if (!mode) return
    this.savePreference(mode)
    this.apply(mode)
  }

  toggle() {
    const currentResolved = document.documentElement.dataset.theme === "dark" ? "dark" : "light"
    const next = currentResolved === "dark" ? "light" : "dark"
    this.savePreference(next)
    this.apply(next)
  }

  preference() {
    try {
      const saved = window.localStorage.getItem(STORAGE_KEY)
      if (saved === "light" || saved === "dark" || saved === "system") return saved
    } catch (_) {
      // Ignore storage access errors in private browsing
    }
    return "system"
  }

  savePreference(mode) {
    try {
      window.localStorage.setItem(STORAGE_KEY, mode)
    } catch (_) {
      // Ignore storage access errors
    }
  }

  apply(mode) {
    const resolved = mode === "system"
      ? (this.mediaQuery.matches ? "dark" : "light")
      : mode

    document.documentElement.dataset.theme = resolved
    document.documentElement.dataset.themePreference = mode
    document.documentElement.style.colorScheme = resolved

    const themeColorMeta = document.querySelector("meta[name='theme-color']")
    if (themeColorMeta) {
      themeColorMeta.setAttribute("content", resolved === "dark" ? "#0b0f17" : "#eef1f6")
    }

    this.optionTargets.forEach((button) => {
      const active = button.dataset.themeMode === mode
      button.classList.toggle("is-active", active)
      button.setAttribute("aria-pressed", String(active))
    })

    if (this.hasToggleIconSunTarget && this.hasToggleIconMoonTarget) {
      this.toggleIconSunTarget.hidden = resolved !== "dark"
      this.toggleIconMoonTarget.hidden = resolved === "dark"
    }
  }
}
