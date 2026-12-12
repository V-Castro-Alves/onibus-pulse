import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["form", "input", "clearButton", "count", "frame"]

  connect() {
    this.timeout = null
    this.updateClearButton()
  }

  disconnect() {
    if (this.timeout) clearTimeout(this.timeout)
  }

  submit() {
    this.updateClearButton()
    if (this.timeout) clearTimeout(this.timeout)
    this.timeout = setTimeout(() => {
      if (this.hasFormTarget) {
        this.formTarget.requestSubmit()
      } else {
        this.element.requestSubmit()
      }
    }, 200)
  }

  clear() {
    if (!this.hasInputTarget) return
    this.inputTarget.value = ""
    this.updateClearButton()
    this.inputTarget.focus()
    if (this.timeout) clearTimeout(this.timeout)
    if (this.hasFormTarget) {
      this.formTarget.requestSubmit()
    }
  }

  syncCount() {
    if (!this.hasCountTarget || !this.hasFrameTarget) return
    const list = this.frameTarget.querySelector("[data-routes-count]")
    if (list) {
      this.countTarget.textContent = list.dataset.routesCount
    }
  }

  updateClearButton() {
    if (!this.hasClearButtonTarget || !this.hasInputTarget) return
    this.clearButtonTarget.hidden = this.inputTarget.value.trim().length === 0
  }
}
