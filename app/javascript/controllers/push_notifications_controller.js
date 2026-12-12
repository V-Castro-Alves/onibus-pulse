import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["status", "statusBadge", "enableButton", "disableButton", "testButton", "promptBanner"]

  async connect() {
    this.vapidPublicKey = document.querySelector("meta[name='vapid-public-key']")?.content

    if (!("serviceWorker" in navigator) || !("PushManager" in window)) {
      this.setStatus("Notificações push não são suportadas neste navegador.")
      this.togglePromptBanner(false)
      return
    }

    if (!this.vapidPublicKey) {
      this.setStatus("Alertas push estão temporariamente indisponíveis.")
      this.togglePromptBanner(false)
      return
    }

    try {
      this.registration = await navigator.serviceWorker.register("/service-worker")
      const existing = await this.registration.pushManager.getSubscription()
      this.updateButtons(Boolean(existing))
    } catch (error) {
      this.setStatus(`Não foi possível inicializar os alertas push: ${error.message}`)
      this.togglePromptBanner(false)
    }
  }

  async enable() {
    if (!this.registration || !this.vapidPublicKey) return

    this.setBusy(true)
    try {
      const permission = await Notification.requestPermission()
      if (permission === "denied") {
        this.setStatus("As notificações estão bloqueadas no navegador. Libere a permissão nas configurações do site para receber alertas.")
        this.togglePromptBanner(false)
        return
      }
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
    } finally {
      this.setBusy(false)
    }
  }

  async disable() {
    if (!this.registration) return

    this.setBusy(true)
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
    } finally {
      this.setBusy(false)
    }
  }

  async sendTest() {
    this.setBusy(true)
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
    } finally {
      this.setBusy(false)
    }
  }

  dismissPrompt() {
    try {
      window.sessionStorage.setItem("onibus-pulse-push-dismissed", "1")
    } catch (_) {}
    this.togglePromptBanner(false)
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
    const dismissed = this.isPromptDismissed()
    const denied = typeof Notification !== "undefined" && Notification.permission === "denied"
    this.togglePromptBanner(!subscribed && !dismissed && !denied)

    if (denied && !subscribed) {
      this.setStatus("As notificações estão bloqueadas no navegador. Libere a permissão nas configurações do site.")
    } else {
      this.setStatus(
        subscribed
          ? "Alertas push estão ativos neste dispositivo."
          : "Ative as notificações push para ser avisado quando seu ônibus estiver chegando."
      )
    }
  }

  setBusy(busy) {
    [this.hasEnableButtonTarget && this.enableButtonTarget,
     this.hasDisableButtonTarget && this.disableButtonTarget,
     this.hasTestButtonTarget && this.testButtonTarget].forEach((btn) => {
      if (btn) btn.disabled = busy
    })
  }

  togglePromptBanner(visible) {
    if (this.hasPromptBannerTarget) {
      this.promptBannerTarget.hidden = !visible
    }
  }

  isPromptDismissed() {
    try {
      return window.sessionStorage.getItem("onibus-pulse-push-dismissed") === "1"
    } catch (_) {
      return false
    }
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
