import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["mapWrapper", "canvas", "toggleButton", "filterInput", "filterClear", "stopItem", "stopCount", "emptyFilter"]
  static values = {
    stops: Array
  }

  connect() {
    this.map = null
    this.tileLayer = null
    this.markersById = new Map()
    this.highlightedStopId = null
    this.mapVisible = true

    this.themeObserver = new MutationObserver(() => this.syncTileLayer())
    this.themeObserver.observe(document.documentElement, { attributes: true, attributeFilter: ["data-theme"] })

    if (this.hasCanvasTarget) {
      this.ensureLeafletLoaded().then(() => this.initMap()).catch(() => this.hideMapControls())
    }
  }

  disconnect() {
    if (this.themeObserver) {
      this.themeObserver.disconnect()
      this.themeObserver = null
    }
    if (this.map) {
      this.map.remove()
      this.map = null
    }
    this.tileLayer = null
    this.markersById.clear()
  }

  ensureLeafletLoaded() {
    if (typeof window.L !== "undefined") return Promise.resolve()

    if (!document.querySelector("link[data-leaflet-css]")) {
      const link = document.createElement("link")
      link.rel = "stylesheet"
      link.href = "https://unpkg.com/leaflet@1.9.4/dist/leaflet.css"
      link.integrity = "sha256-p4NxAoJBhIIN+hmNHrzRCf9tD/miZyoHS5obTRR9BMY="
      link.crossOrigin = ""
      link.dataset.leafletCss = "true"
      document.head.appendChild(link)
    }

    if (window.__leafletLoadingPromise) return window.__leafletLoadingPromise

    window.__leafletLoadingPromise = new Promise((resolve, reject) => {
      const script = document.createElement("script")
      script.src = "https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"
      script.integrity = "sha256-20nQCchB9co0qIjJZRGuk2/Z9VM+kNiyxNV1lvTlZBo="
      script.crossOrigin = ""
      script.onload = () => resolve()
      script.onerror = () => reject(new Error("Leaflet failed to load"))
      document.head.appendChild(script)
    })

    return window.__leafletLoadingPromise
  }

  hideMapControls() {
    if (this.hasMapWrapperTarget) this.mapWrapperTarget.hidden = true
    if (this.hasToggleButtonTarget) this.toggleButtonTarget.hidden = true
  }

  initMap() {
    if (!this.element.isConnected || !this.hasCanvasTarget || typeof window.L === "undefined") return

    const validStops = (this.stopsValue || []).filter((stop) => this.hasValidCoords(stop))
    if (validStops.length === 0) {
      this.hideMapControls()
      return
    }

    const L = window.L
    this.map = L.map(this.canvasTarget, {
      zoomControl: true,
      scrollWheelZoom: false
    })

    this.syncTileLayer()

    const latLngs = validStops.map((stop) => [stop.lat, stop.lon])

    if (latLngs.length > 1) {
      L.polyline(latLngs, {
        color: "#09090b",
        weight: 3.5,
        opacity: 0.78,
        lineJoin: "round"
      }).addTo(this.map)
    }

    validStops.forEach((stop, index) => {
      const isTerminal = index === 0 || index === validStops.length - 1
      const marker = L.circleMarker([stop.lat, stop.lon], this.markerStyle({ isTerminal }))
        .addTo(this.map)

      marker.bindPopup(this.popupElement(stop), {
        closeButton: true,
        maxWidth: 240
      })

      this.markersById.set(String(stop.stop_id), { marker, stop, isTerminal })
    })

    const bounds = L.latLngBounds(latLngs)
    this.map.fitBounds(bounds, { padding: [22, 22], maxZoom: 15 })

    // Ensure proper sizing inside Turbo Frame flex containers
    setTimeout(() => {
      if (this.map) this.map.invalidateSize()
    }, 100)
  }

  syncTileLayer() {
    if (!this.map || typeof window.L === "undefined") return
    const isDark = document.documentElement.dataset.theme === "dark"
    const url = isDark
      ? "https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png"
      : "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png"

    if (this.tileLayer) {
      this.map.removeLayer(this.tileLayer)
    }
    this.tileLayer = window.L.tileLayer(url, {
      attribution: "&copy; OpenStreetMap &copy; CARTO",
      maxZoom: 19
    }).addTo(this.map)
  }

  toggleMap() {
    if (!this.hasMapWrapperTarget) return
    this.mapVisible = !this.mapVisible
    this.mapWrapperTarget.hidden = !this.mapVisible

    if (this.hasToggleButtonTarget) {
      this.toggleButtonTarget.setAttribute("aria-expanded", String(this.mapVisible))
      this.toggleButtonTarget.textContent = this.mapVisible ? "Ocultar mapa" : "Mostrar mapa"
    }

    if (this.mapVisible && this.map) {
      setTimeout(() => this.map.invalidateSize(), 60)
    }
  }

  highlight(event) {
    if (!this.map || !this.mapVisible) return
    const stopId = event.currentTarget.dataset.stopId
    if (!stopId || stopId === this.highlightedStopId) return

    this.resetHighlight()
    const entry = this.markersById.get(String(stopId))
    if (!entry) return

    this.highlightedStopId = String(stopId)
    entry.marker.setStyle(this.markerStyle({ isTerminal: entry.isTerminal, highlighted: true }))
    entry.marker.bringToFront()
  }

  clearHighlight() {
    this.resetHighlight()
  }

  resetHighlight() {
    if (!this.highlightedStopId) return
    const prev = this.markersById.get(this.highlightedStopId)
    if (prev) {
      prev.marker.setStyle(this.markerStyle({ isTerminal: prev.isTerminal }))
    }
    this.highlightedStopId = null
  }

  filter() {
    if (!this.hasFilterInputTarget) return
    const rawTerm = this.filterInputTarget.value.trim()
    const term = this.normalizeText(rawTerm)

    if (this.hasFilterClearTarget) {
      this.filterClearTarget.hidden = rawTerm.length === 0
    }

    let visibleCount = 0
    const visibleCoords = []

    this.stopItemTargets.forEach((item) => {
      const name = this.normalizeText(item.dataset.stopName || "")
      const matches = term.length === 0 || name.includes(term)
      item.hidden = !matches

      const stopId = String(item.dataset.stopId || "")
      const entry = this.markersById.get(stopId)
      if (entry) {
        entry.marker.setStyle(this.markerStyle({
          isTerminal: entry.isTerminal,
          dimmed: !matches
        }))
        if (matches) visibleCoords.push([entry.stop.lat, entry.stop.lon])
      }

      if (matches) visibleCount += 1
    })

    if (this.hasStopCountTarget) {
      this.stopCountTarget.textContent = String(visibleCount)
    }
    if (this.hasEmptyFilterTarget) {
      this.emptyFilterTarget.hidden = visibleCount > 0
    }

    if (this.map && this.mapVisible && visibleCoords.length > 0 && typeof window.L !== "undefined") {
      const bounds = window.L.latLngBounds(visibleCoords)
      this.map.fitBounds(bounds, { padding: [24, 24], maxZoom: 15 })
    }
  }

  clearFilter() {
    if (!this.hasFilterInputTarget) return
    this.filterInputTarget.value = ""
    this.filter()
    this.filterInputTarget.focus()
  }

  markerStyle({ isTerminal = false, highlighted = false, dimmed = false } = {}) {
    if (highlighted) {
      return {
        radius: 8,
        fillColor: "#16a34a",
        color: "#ffffff",
        weight: 2.5,
        opacity: 1,
        fillOpacity: 1
      }
    }
    if (dimmed) {
      return {
        radius: 4,
        fillColor: "#94a3b8",
        color: "#ffffff",
        weight: 1,
        opacity: 0.35,
        fillOpacity: 0.25
      }
    }
    return {
      radius: isTerminal ? 7 : 5,
      fillColor: isTerminal ? "#2563eb" : "#ffffff",
      color: "#2563eb",
      weight: isTerminal ? 2.5 : 2,
      opacity: 1,
      fillOpacity: 1
    }
  }

  popupElement(stop) {
    const container = document.createElement("div")
    container.className = "map-stop-popup"

    const order = document.createElement("div")
    order.className = "map-stop-popup-order"
    order.textContent = `Ponto #${stop.stop_order}`

    const title = document.createElement("strong")
    title.className = "map-stop-popup-name"
    title.textContent = stop.stop_name

    const link = document.createElement("a")
    link.className = "map-stop-popup-cta"
    link.href = stop.eta_url
    link.dataset.turboFrame = "explore_pane"
    link.textContent = "Ver previsões ao vivo →"

    container.append(order, title, link)
    return container
  }

  hasValidCoords(stop) {
    return typeof stop.lat === "number" &&
      typeof stop.lon === "number" &&
      Number.isFinite(stop.lat) &&
      Number.isFinite(stop.lon) &&
      (stop.lat !== 0 || stop.lon !== 0)
  }

  normalizeText(text) {
    return text.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
  }
}
