import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["frame", "button"]
  static values = {
    interval: { type: Number, default: 30000 },
    url: { type: String, default: "" }
  }

  connect() {
    this.handleFrameDone = () => {
      if (this.hasButtonTarget) {
        this.buttonTarget.classList.remove("spinning")
        this.buttonTarget.disabled = false
      }
    }

    this.handleVisibilityChange = () => {
      if (document.hidden) {
        this.stopPolling()
      } else {
        this.refresh()
        this.startPolling()
      }
    }

    if (this.hasFrameTarget) {
      this.frameTarget.addEventListener("turbo:frame-load", this.handleFrameDone)
      this.frameTarget.addEventListener("turbo:fetch-request-error", this.handleFrameDone)
      this.frameTarget.addEventListener("turbo:frame-missing", this.handleFrameDone)
    }

    document.addEventListener("visibilitychange", this.handleVisibilityChange)
    if (!document.hidden) {
      this.startPolling()
    }
  }

  disconnect() {
    this.stopPolling()
    document.removeEventListener("visibilitychange", this.handleVisibilityChange)
    if (this.hasFrameTarget && this.handleFrameDone) {
      this.frameTarget.removeEventListener("turbo:frame-load", this.handleFrameDone)
      this.frameTarget.removeEventListener("turbo:fetch-request-error", this.handleFrameDone)
      this.frameTarget.removeEventListener("turbo:frame-missing", this.handleFrameDone)
    }
  }

  refresh() {
    if (!this.hasFrameTarget) return

    if (this.hasButtonTarget) {
      this.buttonTarget.classList.add("spinning")
      this.buttonTarget.disabled = true
    }

    const targetUrl = this.urlValue || this.frameTarget.getAttribute("src") || window.location.href
    this.frameTarget.src = targetUrl
    this.frameTarget.reload()
  }

  startPolling() {
    this.stopPolling()
    this.timer = setInterval(() => this.refresh(), this.intervalValue)
  }

  stopPolling() {
    if (this.timer) {
      clearInterval(this.timer)
      this.timer = null
    }
  }
}
