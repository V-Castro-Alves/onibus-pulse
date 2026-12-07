import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["status", "statusBadge", "enableButton", "disableButton", "testButton"]

  async connect() {
    this.vapidPublicKey = document.querySelector("meta[name='vapid-public-key']")?.content

    if (!("serviceWorker" in navigator) || !("PushManager" in window)) {
      this.setStatus("Notificações push não são suportadas neste navegador.")
      return
    }

    if (!this.vapidPublicKey) {
      this.setStatus("Chaves de notificação ainda não configuradas (execute bin/rails web_push:generate_keys).")
      return
    }

    try {
      this.registration = await navigator.serviceWorker.register("/service-worker")
      const existing = await this.registration.pushManager.getSubscription()
      this.updateButtons(Boolean(existing))
    } catch (error) {
      this.setStatus(`Não foi possível inicializar as notificações push: ${error.message}`)
    }
  }

  async enable() {
    if (!this.registration || !this.vapidPublicKey) return

    try {
      const permission = await Notification.requestPermission()
      if (permission !== "granted") {
        this.setStatus("A permissão para notificações não foi concedida.")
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

      if (!response.ok) throw new Error("Falha ao salvar a inscrição de notificações")
      this.updateButtons(true)
      this.setStatus("Alertas push ativados neste dispositivo.")
    } catch (error) {
      this.setStatus(`Não foi possível ativar os alertas: ${error.message}`)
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
      this.setStatus("Alertas push desativados neste dispositivo.")
    } catch (error) {
      this.setStatus(`Não foi possível desativar os alertas: ${error.message}`)
    }
  }

  async sendTest() {
    try {
      const response = await fetch("/push_subscriptions/test", {
        method: "POST",
        headers: this.requestHeaders()
      })
      const data = await response.json()
      if (!response.ok) throw new Error(data.error || "Falha no teste")
      this.setStatus(`Alerta de teste enviado para ${data.delivered} dispositivo(s).`)
    } catch (error) {
      this.setStatus(`Falha no teste: ${error.message}`)
    }
  }

  updateButtons(subscribed) {
    if (this.hasEnableButtonTarget) this.enableButtonTarget.hidden = subscribed
    if (this.hasDisableButtonTarget) this.disableButtonTarget.hidden = !subscribed
    if (this.hasTestButtonTarget) this.testButtonTarget.hidden = !subscribed
    if (this.hasStatusBadgeTarget) {
      this.statusBadgeTarget.textContent = subscribed ? "Ativo" : "Desativado"
      this.statusBadgeTarget.classList.toggle("is-active", subscribed)
      this.statusBadgeTarget.classList.toggle("is-off", !subscribed)
    }
    this.setStatus(
      subscribed
        ? "Alertas push estão ativos neste dispositivo."
        : "Ative as notificações push para ser avisado quando seu ônibus estiver chegando."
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
