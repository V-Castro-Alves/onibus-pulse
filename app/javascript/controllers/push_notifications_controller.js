import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["status", "enableButton", "disableButton", "testButton"]

  async connect() {
    this.vapidPublicKey = document.querySelector("meta[name='vapid-public-key']")?.content

    if (!("serviceWorker" in navigator) || !("PushManager" in window)) {
      this.setStatus("Web Push is not supported in this browser.")
      return
    }

    if (!this.vapidPublicKey) {
      this.setStatus("Push keys not configured yet (run bin/rails web_push:generate_keys).")
      return
    }

    try {
      this.registration = await navigator.serviceWorker.register("/service-worker")
      const existing = await this.registration.pushManager.getSubscription()
      this.updateButtons(Boolean(existing))
    } catch (error) {
      this.setStatus(`Could not initialize push notifications: ${error.message}`)
    }
  }

  async enable() {
    if (!this.registration || !this.vapidPublicKey) return

    try {
      const permission = await Notification.requestPermission()
      if (permission !== "granted") {
        this.setStatus("Notification permission was not granted.")
        return
      }

      const subscription = await this.registration.pushManager.subscribe({
        userVisibleOnly: true,
        applicationServerKey: this.urlBase64ToUint8Array(this.vapidPublicKey)
      })

      const json = subscription.toJSON()
      const response = await fetch("/push_subscriptions", {
        method: "POST",
        headers: this.requestHeaders(),
        body: JSON.stringify({
          push_subscription: {
            endpoint: json.endpoint,
            p256dh_key: json.keys.p256dh,
            auth_key: json.keys.auth
          }
        })
      })

      if (!response.ok) throw new Error("Failed to save push subscription")
      this.updateButtons(true)
      this.setStatus("Web Push alerts enabled on this device.")
    } catch (error) {
      this.setStatus(`Could not enable alerts: ${error.message}`)
    }
  }

  async disable() {
    if (!this.registration) return

    try {
      const subscription = await this.registration.pushManager.getSubscription()
      if (subscription) {
        await fetch(`/push_subscriptions?endpoint=${encodeURIComponent(subscription.endpoint)}`, {
          method: "DELETE",
          headers: this.requestHeaders()
        })
        await subscription.unsubscribe()
      }

      this.updateButtons(false)
      this.setStatus("Web Push alerts disabled on this device.")
    } catch (error) {
      this.setStatus(`Could not disable alerts: ${error.message}`)
    }
  }

  async sendTest() {
    try {
      const response = await fetch("/push_subscriptions/test", {
        method: "POST",
        headers: this.requestHeaders()
      })
      const data = await response.json()
      if (!response.ok) throw new Error(data.error || "Test failed")
      this.setStatus(`Sent test alert to ${data.delivered} device(s).`)
    } catch (error) {
      this.setStatus(`Test failed: ${error.message}`)
    }
  }

  updateButtons(subscribed) {
    if (this.hasEnableButtonTarget) this.enableButtonTarget.hidden = subscribed
    if (this.hasDisableButtonTarget) this.disableButtonTarget.hidden = !subscribed
    if (this.hasTestButtonTarget) this.testButtonTarget.hidden = !subscribed
    this.setStatus(
      subscribed
        ? "Web Push alerts are active on this device."
        : "Enable Web Push to get notified when your pinned bus approaches."
    )
  }

  setStatus(message) {
    if (this.hasStatusTarget) this.statusTarget.textContent = message
  }

  requestHeaders() {
    const token = document.querySelector("meta[name='csrf-token']")?.content
    return {
      "Content-Type": "application/json",
      "Accept": "application/json",
      ...(token ? { "X-CSRF-Token": token } : {})
    }
  }

  urlBase64ToUint8Array(base64String) {
    const padding = "=".repeat((4 - (base64String.length % 4)) % 4)
    const base64 = (base64String + padding).replace(/-/g, "+").replace(/_/g, "/")
    const rawData = window.atob(base64)
    return Uint8Array.from([...rawData].map((char) => char.charCodeAt(0)))
  }
}
