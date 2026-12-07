import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["frame", "button"]
  static values = {
    interval: { type: Number, default: 30000 },
    url: { type: String, default: "" }
  }

  connect() {
    this.handleFrameLoad = () => {
      if (this.hasButtonTarget) {
        this.buttonTarget.classList.remove("spinning")
        this.buttonTarget.disabled = false
      }
    }

    if (this.hasFrameTarget) {
      this.frameTarget.addEventListener("turbo:frame-load", this.handleFrameLoad)
    }

    this.startPolling()
  }

  disconnect() {
    this.stopPolling()
    if (this.hasFrameTarget && this.handleFrameLoad) {
      this.frameTarget.removeEventListener("turbo:frame-load", this.handleFrameLoad)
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
