import { Controller } from "@hotwired/stimulus"

const MAPLIBRE_VERSION = "5.3.0"
const MAPLIBRE_CSS = `https://unpkg.com/maplibre-gl@${MAPLIBRE_VERSION}/dist/maplibre-gl.css`
const MAPLIBRE_JS = `https://unpkg.com/maplibre-gl@${MAPLIBRE_VERSION}/dist/maplibre-gl.js`
const STYLE_LIGHT = "https://tiles.openfreemap.org/styles/positron"
const STYLE_DARK = "https://tiles.openfreemap.org/styles/dark"
const MINUTES_PER_STOP = 2

export default class extends Controller {
  static targets = ["canvas", "wrapper", "toggleButton", "statusText"]
  static values = {
    payload: Object
  }

  connect() {
    this.map = null
    this.markers = []
    this.mapVisible = true
    this.currentTheme = this.resolvedTheme()

    this.themeObserver = new MutationObserver(() => this.handleThemeChange())
    this.themeObserver.observe(document.documentElement, { attributes: true, attributeFilter: ["data-theme"] })

    if (this.hasCanvasTarget && this.payloadValue && Array.isArray(this.payloadValue.stops) && this.payloadValue.stops.length > 0) {
      this.ensureMapLibreLoaded().then(() => this.initMap()).catch(() => this.hidePanel())
    } else {
      this.hidePanel()
    }
  }

  disconnect() {
    if (this.themeObserver) {
      this.themeObserver.disconnect()
      this.themeObserver = null
    }
    this.clearMarkers()
    if (this.map) {
      this.map.remove()
      this.map = null
    }
  }

  ensureMapLibreLoaded() {
    if (typeof window.maplibregl !== "undefined") return Promise.resolve()

    if (!document.querySelector("link[data-maplibre-css]")) {
      const link = document.createElement("link")
      link.rel = "stylesheet"
      link.href = MAPLIBRE_CSS
      link.dataset.maplibreCss = "true"
      document.head.appendChild(link)
    }

    if (window.__maplibreLoadingPromise) return window.__maplibreLoadingPromise

    window.__maplibreLoadingPromise = new Promise((resolve, reject) => {
      const script = document.createElement("script")
      script.src = MAPLIBRE_JS
      script.onload = () => resolve()
      script.onerror = () => reject(new Error("MapLibre GL failed to load"))
      document.head.appendChild(script)
    })

    return window.__maplibreLoadingPromise
  }

  resolvedTheme() {
    return document.documentElement.dataset.theme === "dark" ? "dark" : "light"
  }

  styleUrlFor(theme) {
    return theme === "dark" ? STYLE_DARK : STYLE_LIGHT
  }

  hidePanel() {
    this.element.hidden = true
  }

  toggle() {
    if (!this.hasWrapperTarget) return
    this.mapVisible = !this.mapVisible
    this.wrapperTarget.hidden = !this.mapVisible

    if (this.hasToggleButtonTarget) {
      this.toggleButtonTarget.setAttribute("aria-expanded", String(this.mapVisible))
      this.toggleButtonTarget.textContent = this.mapVisible ? "Ocultar mapa" : "Mostrar mapa"
    }

    if (this.mapVisible && this.map) {
      setTimeout(() => this.map.resize(), 60)
    }
  }

  initMap() {
    if (!this.element.isConnected || !this.hasCanvasTarget || typeof window.maplibregl === "undefined") return

    const stops = this.payloadValue.stops
    const targetIdx = this.findTargetIndex(stops, this.payloadValue.target_stop_id)
    const targetStop = stops[targetIdx] || stops[stops.length - 1]
    const bus = this.payloadValue.bus
    const busIdx = bus ? this.estimateBusIndex(targetIdx, bus) : null

    if (this.hasStatusTextTarget) {
      if (bus && busIdx !== null) {
        const stopsAway = Math.max(0, targetIdx - busIdx)
        this.statusTextTarget.textContent = stopsAway === 0
          ? `Ônibus #${bus.vehicle_prefix} chegando ao seu ponto`
          : `Ônibus #${bus.vehicle_prefix} · ~${stopsAway} ${stopsAway === 1 ? "ponto" : "pontos"} antes`
      } else {
        this.statusTextTarget.textContent = `Trajeto da Linha ${this.payloadValue.route_id} · ${stops.length} pontos`
      }
    }

    const maplibregl = window.maplibregl
    this.map = new maplibregl.Map({
      container: this.canvasTarget,
      style: this.styleUrlFor(this.currentTheme),
      center: [targetStop.lon, targetStop.lat],
      zoom: 13.5,
      attributionControl: { compact: true }
    })

    this.map.scrollZoom.disable()

    this.map.on("load", () => {
      this.renderLayers(stops, targetIdx, busIdx, bus)
      this.renderMarkers(stops, targetIdx, busIdx, bus)
      this.fitRelevantBounds(stops, targetIdx, busIdx)
    })
  }

  handleThemeChange() {
    const nextTheme = this.resolvedTheme()
    if (!this.map || nextTheme === this.currentTheme) return

    this.currentTheme = nextTheme
    const stops = this.payloadValue.stops
    const targetIdx = this.findTargetIndex(stops, this.payloadValue.target_stop_id)
    const bus = this.payloadValue.bus
    const busIdx = bus ? this.estimateBusIndex(targetIdx, bus) : null

    this.map.setStyle(this.styleUrlFor(nextTheme))
    this.map.once("style.load", () => {
      this.renderLayers(stops, targetIdx, busIdx, bus)
    })
  }

  renderLayers(stops, targetIdx, busIdx, bus) {
    if (!this.map || stops.length < 2) return

    const fullCoords = stops.map((s) => [s.lon, s.lat])
    this.upsertLine("commute-route-full", fullCoords, {
      color: this.currentTheme === "dark" ? "#71717a" : "#a1a1aa",
      width: 3,
      opacity: 0.7
    })

    if (bus && busIdx !== null && targetIdx >= busIdx) {
      const approachingCoords = stops.slice(busIdx, targetIdx + 1).map((s) => [s.lon, s.lat])
      if (approachingCoords.length >= 2) {
        const activeColor = bus.severity === "severe"
          ? "#dc2626"
          : (bus.severity === "delayed" ? "#d97706" : "#059669")
        this.upsertLine("commute-route-live", approachingCoords, {
          color: activeColor,
          width: 4.5,
          opacity: 0.95
        })
      }
    }
  }

  upsertLine(id, coordinates, { color, width, opacity }) {
    const geojson = {
      type: "Feature",
      geometry: { type: "LineString", coordinates }
    }
    if (this.map.getSource(id)) {
      this.map.getSource(id).setData(geojson)
    } else {
      this.map.addSource(id, { type: "geojson", data: geojson })
    }
    if (!this.map.getLayer(`${id}-layer`)) {
      this.map.addLayer({
        id: `${id}-layer`,
        type: "line",
        source: id,
        layout: { "line-join": "round", "line-cap": "round" },
        paint: { "line-color": color, "line-width": width, "line-opacity": opacity }
      })
    }
  }

  renderMarkers(stops, targetIdx, busIdx, bus) {
    this.clearMarkers()
    const maplibregl = window.maplibregl

    const targetStop = stops[targetIdx] || stops[stops.length - 1]
    if (targetStop) {
      const targetEl = document.createElement("div")
      targetEl.className = "ml-target-marker"
      targetEl.title = targetStop.stop_name
      const targetMarker = new maplibregl.Marker({ element: targetEl })
        .setLngLat([targetStop.lon, targetStop.lat])
        .addTo(this.map)
      this.markers.push(targetMarker)
    }

    if (bus && busIdx !== null && stops[busIdx]) {
      const busStop = stops[busIdx]
      const busEl = document.createElement("div")
      busEl.className = `ml-bus-marker is-${bus.severity || "on-time"}`
      const label = bus.status === "Arrived" ? "Agora" : `${bus.remaining_minutes} min`
      busEl.innerHTML = `<span class="ml-bus-dot"></span><span class="ml-bus-tag">#${bus.vehicle_prefix} · ${label}</span>`
      const busMarker = new maplibregl.Marker({ element: busEl, anchor: "bottom" })
        .setLngLat([busStop.lon, busStop.lat])
        .addTo(this.map)
      this.markers.push(busMarker)
    }
  }

  clearMarkers() {
    this.markers.forEach((m) => m.remove())
    this.markers = []
  }

  fitRelevantBounds(stops, targetIdx, busIdx) {
    if (!this.map || typeof window.maplibregl === "undefined") return
    const slice = busIdx !== null
      ? stops.slice(Math.max(0, busIdx - 1), Math.min(stops.length, targetIdx + 2))
      : stops

    const bounds = new window.maplibregl.LngLatBounds()
    slice.forEach((s) => bounds.extend([s.lon, s.lat]))
    this.map.fitBounds(bounds, { padding: 36, maxZoom: 15, duration: 250 })
  }

  findTargetIndex(stops, targetStopId) {
    const idx = stops.findIndex((s) => String(s.stop_id) === String(targetStopId))
    return idx >= 0 ? idx : stops.length - 1
  }

  estimateBusIndex(targetIdx, bus) {
    if (bus.status === "Arrived" || bus.remaining_minutes <= 0) return targetIdx
    const estimatedStopsAway = Math.max(1, Math.round(bus.remaining_minutes / MINUTES_PER_STOP))
    return Math.max(0, targetIdx - estimatedStopsAway)
  }
}
