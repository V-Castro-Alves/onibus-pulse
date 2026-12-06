import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["frame", "button"]
  static values = {
    interval: { type: Number, default: 30000 }
  }

  connect() {
    this.startPolling()
  }

  disconnect() {
    this.stopPolling()
  }

  refresh() {
    if (!this.hasFrameTarget) return

    if (this.hasButtonTarget) {
      this.buttonTarget.classList.add("spinning")
      this.buttonTarget.disabled = true
    }

    this.frameTarget.src = window.location.href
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
