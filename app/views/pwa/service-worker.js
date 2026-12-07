self.addEventListener("push", (event) => {
  const payload = event.data ? event.data.json() : {}
  const title = payload.title || "Onibus Pulse"
  const options = {
    body: payload.body || "A atualização do seu ônibus está pronta.",
    icon: "/icon.png",
    badge: "/icon.png",
    tag: payload.tag || "onibus-pulse",
    renotify: true,
    data: {
      path: payload.path || "/"
    }
  }

  event.waitUntil(self.registration.showNotification(title, options))
})

self.addEventListener("notificationclick", (event) => {
  event.notification.close()
  const targetPath = (event.notification.data && event.notification.data.path) || "/"

  event.waitUntil(
    clients.matchAll({ type: "window", includeUncontrolled: true }).then((clientList) => {
      for (let i = 0; i < clientList.length; i++) {
        const client = clientList[i]
        const clientPath = new URL(client.url).pathname
        if (clientPath === targetPath && "focus" in client) {
          return client.focus()
        }
      }

      if (clients.openWindow) {
        return clients.openWindow(targetPath)
      }
    })
  )
})
