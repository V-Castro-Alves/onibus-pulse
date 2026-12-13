import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["mapWrapper", "canvas", "toggleButton", "filterInput", "filterClear", "stopItem", "stopCount", "emptyFilter"]
  static values = {
    stops: Array
  }

  connect() {
    this.map = null
    this.markersById = new Map()
    this.highlightedStopId = null
    this.mapVisible = true

    if (this.hasCanvasTarget) {
      this.initMapWhenReady()
    }
  }

  disconnect() {
    if (this.retryTimer) clearTimeout(this.retryTimer)
    if (this.map) {
      this.map.remove()
      this.map = null
    }
    this.markersById.clear()
  }

  initMapWhenReady(attempts = 0) {
    if (typeof window.L !== "undefined") {
      this.initMap()
    } else if (attempts < 25) {
      this.retryTimer = setTimeout(() => this.initMapWhenReady(attempts + 1), 150)
    } else if (this.hasMapWrapperTarget) {
      this.mapWrapperTarget.hidden = true
    }
  }

  initMap() {
    const validStops = (this.stopsValue || []).filter((stop) => this.hasValidCoords(stop))
    if (validStops.length === 0) {
      if (this.hasMapWrapperTarget) this.mapWrapperTarget.hidden = true
      return
    }

    const L = window.L
    this.map = L.map(this.canvasTarget, {
      zoomControl: true,
      scrollWheelZoom: false
    })

    L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
      attribution: "&copy; OpenStreetMap",
      maxZoom: 19
    }).addTo(this.map)

    const latLngs = validStops.map((stop) => [stop.lat, stop.lon])

    if (latLngs.length > 1) {
      L.polyline(latLngs, {
        color: "#2563eb",
        weight: 3.5,
        opacity: 0.72,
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
