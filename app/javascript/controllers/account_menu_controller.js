import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["trigger", "panel"]

  connect() {
    this.handleOutsideClick = (event) => {
      if (!this.element.contains(event.target)) {
        this.close()
      }
    }
    this.handleKeydown = (event) => {
      if (event.key === "Escape") {
        this.close()
      }
    }
    this.handleBeforeVisit = () => this.close()

    document.addEventListener("click", this.handleOutsideClick)
    document.addEventListener("keydown", this.handleKeydown)
    document.addEventListener("turbo:before-visit", this.handleBeforeVisit)
  }

  disconnect() {
    document.removeEventListener("click", this.handleOutsideClick)
    document.removeEventListener("keydown", this.handleKeydown)
    document.removeEventListener("turbo:before-visit", this.handleBeforeVisit)
  }

  toggle(event) {
    event.stopPropagation()
    const isOpen = !this.panelTarget.hidden
    if (isOpen) {
      this.close()
    } else {
      this.open()
    }
  }

  open() {
    this.panelTarget.hidden = false
    if (this.hasTriggerTarget) {
      this.triggerTarget.setAttribute("aria-expanded", "true")
    }
  }

  close() {
    if (this.hasPanelTarget) {
      this.panelTarget.hidden = true
    }
    if (this.hasTriggerTarget) {
      this.triggerTarget.setAttribute("aria-expanded", "false")
    }
  }
}
