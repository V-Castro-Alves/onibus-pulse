import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["messages", "emptyState"]

  connect() {
    this.scrollToBottom()
  }

  submitStart(event) {
    const form = event.target
    if (!form || form.tagName !== "FORM") return

    const promptText = this.extractPrompt(form)
    this.setControlsDisabled(true)

    if (this.hasEmptyStateTarget) {
      this.emptyStateTarget.hidden = true
    }

    if (this.hasMessagesTarget) {
      this.removePendingBubbles()
      if (promptText) {
        this.messagesTarget.appendChild(this.buildPendingUserBubble(promptText))
      }
      this.messagesTarget.appendChild(this.buildThinkingBubble())
      this.scrollToBottom()
    }
  }

  submitEnd() {
    this.removePendingBubbles()
    this.setControlsDisabled(false)
    this.scrollToBottom()
  }

  extractPrompt(form) {
    const field = form.querySelector("input[name='prompt'], textarea[name='prompt']")
    if (field && field.value.trim().length > 0) return field.value.trim()

    try {
      const url = new URL(form.action, window.location.origin)
      const queryPrompt = url.searchParams.get("prompt")
      return queryPrompt ? queryPrompt.trim() : ""
    } catch (_) {
      return ""
    }
  }

  setControlsDisabled(disabled) {
    this.element.querySelectorAll(".starter-chip, .chat-send-button").forEach((el) => {
      if (disabled) {
        el.dataset.wasDisabled = String(el.disabled)
        el.disabled = true
      } else if (el.dataset.wasDisabled !== "true") {
        el.disabled = false
      }
    })
  }

  buildPendingUserBubble(text) {
    const bubble = document.createElement("div")
    bubble.className = "chat-bubble user is-pending"
    bubble.dataset.pendingBubble = "true"

    const role = document.createElement("div")
    role.className = "chat-role"
    role.textContent = "Você"

    const content = document.createElement("div")
    content.className = "chat-content"
    const p = document.createElement("p")
    p.textContent = text
    content.appendChild(p)

    bubble.append(role, content)
    return bubble
  }

  buildThinkingBubble() {
    const bubble = document.createElement("div")
    bubble.className = "chat-bubble assistant is-thinking"
    bubble.dataset.pendingBubble = "true"
    bubble.setAttribute("role", "status")
    bubble.setAttribute("aria-live", "polite")

    const role = document.createElement("div")
    role.className = "chat-role"
    role.textContent = "Onibus Pulse IA"

    const indicator = document.createElement("div")
    indicator.className = "thinking-indicator"
    indicator.innerHTML = "<span class=\"thinking-dot\"></span><span class=\"thinking-dot\"></span><span class=\"thinking-dot\"></span><span class=\"thinking-label\">Consultando horários…</span>"

    bubble.append(role, indicator)
    return bubble
  }

  removePendingBubbles() {
    if (!this.hasMessagesTarget) return
    this.messagesTarget.querySelectorAll("[data-pending-bubble='true']").forEach((el) => el.remove())
  }

  scrollToBottom() {
    if (!this.hasMessagesTarget) return
    const last = this.messagesTarget.lastElementChild
    if (last && typeof last.scrollIntoView === "function") {
      last.scrollIntoView({ behavior: "smooth", block: "end" })
    }
  }
}
