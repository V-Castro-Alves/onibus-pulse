import { Controller } from "@hotwired/stimulus"

const MAPLIBRE_VERSION = "5.3.0"
const MAPLIBRE_CSS = `https://unpkg.com/maplibre-gl@${MAPLIBRE_VERSION}/dist/maplibre-gl.css`
const MAPLIBRE_JS = `https://unpkg.com/maplibre-gl@${MAPLIBRE_VERSION}/dist/maplibre-gl.js`
const STYLE_LIGHT = "https://tiles.openfreemap.org/styles/positron"
const STYLE_DARK = "https://tiles.openfreemap.org/styles/dark"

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
    this.activePopup = null
    this.validStops = []
    this.currentTheme = this.resolvedTheme()

    this.themeObserver = new MutationObserver(() => this.handleThemeChange())
    this.themeObserver.observe(document.documentElement, { attributes: true, attributeFilter: ["data-theme"] })

    if (this.hasCanvasTarget) {
      this.ensureMapLibreLoaded().then(() => this.initMap()).catch(() => this.hideMapControls())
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

  hideMapControls() {
    if (this.hasMapWrapperTarget) this.mapWrapperTarget.hidden = true
    if (this.hasToggleButtonTarget) this.toggleButtonTarget.hidden = true
  }

  initMap() {
    if (!this.element.isConnected || !this.hasCanvasTarget || typeof window.maplibregl === "undefined") return

    this.validStops = (this.stopsValue || []).filter((stop) => this.hasValidCoords(stop))
    if (this.validStops.length === 0) {
      this.hideMapControls()
      return
    }

    const maplibregl = window.maplibregl
    const first = this.validStops[0]

    this.map = new maplibregl.Map({
      container: this.canvasTarget,
      style: this.styleUrlFor(this.currentTheme),
      center: [first.lon, first.lat],
      zoom: 13,
      attributionControl: { compact: true }
    })

    this.map.addControl(new maplibregl.NavigationControl({ showCompass: false }), "top-right")
    this.map.scrollZoom.disable()

    this.map.on("load", () => {
      this.addRouteLayer()
      this.renderStopMarkers()
      this.fitStops(this.validStops)
    })
  }

  handleThemeChange() {
    const nextTheme = this.resolvedTheme()
    if (!this.map || nextTheme === this.currentTheme) return

    this.currentTheme = nextTheme
    this.map.setStyle(this.styleUrlFor(nextTheme))
    this.map.once("style.load", () => {
      this.addRouteLayer()
    })
  }

  addRouteLayer() {
    if (!this.map || this.validStops.length < 2) return
    const coordinates = this.validStops.map((stop) => [stop.lon, stop.lat])

    if (this.map.getSource("route-line")) {
      this.map.getSource("route-line").setData({
        type: "Feature",
        geometry: { type: "LineString", coordinates }
      })
    } else {
      this.map.addSource("route-line", {
        type: "geojson",
        data: {
          type: "Feature",
          geometry: { type: "LineString", coordinates }
        }
      })
    }

    if (!this.map.getLayer("route-line-layer")) {
      this.map.addLayer({
        id: "route-line-layer",
        type: "line",
        source: "route-line",
        layout: {
          "line-join": "round",
          "line-cap": "round"
        },
        paint: {
          "line-color": this.currentTheme === "dark" ? "#fafafa" : "#09090b",
          "line-width": 3.5,
          "line-opacity": 0.78
        }
      })
    }
  }

  renderStopMarkers() {
    this.clearMarkers()
    const maplibregl = window.maplibregl

    this.validStops.forEach((stop, index) => {
      const isTerminal = index === 0 || index === this.validStops.length - 1
      const dot = document.createElement("button")
      dot.type = "button"
      dot.className = `ml-stop-marker${isTerminal ? " is-terminal" : ""}`
      dot.setAttribute("aria-label", `Ponto ${stop.stop_order}: ${stop.stop_name}`)

      const popup = new maplibregl.Popup({ offset: 12, maxWidth: "240px" })
        .setDOMContent(this.popupElement(stop))

      const marker = new maplibregl.Marker({ element: dot })
        .setLngLat([stop.lon, stop.lat])
        .setPopup(popup)
        .addTo(this.map)

      this.markersById.set(String(stop.stop_id), { marker, dot, stop, isTerminal })
    })
  }

  clearMarkers() {
    this.markersById.forEach(({ marker }) => marker.remove())
    this.markersById.clear()
  }

  fitStops(stops) {
    if (!this.map || stops.length === 0 || typeof window.maplibregl === "undefined") return
    const bounds = new window.maplibregl.LngLatBounds()
    stops.forEach((stop) => bounds.extend([stop.lon, stop.lat]))
    this.map.fitBounds(bounds, { padding: 28, maxZoom: 15, duration: 300 })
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
      setTimeout(() => this.map.resize(), 60)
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
    entry.dot.classList.add("is-highlighted")
  }

  clearHighlight() {
    this.resetHighlight()
  }

  resetHighlight() {
    if (!this.highlightedStopId) return
    const prev = this.markersById.get(this.highlightedStopId)
    if (prev) {
      prev.dot.classList.remove("is-highlighted")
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
    const visibleStops = []

    this.stopItemTargets.forEach((item) => {
      const name = this.normalizeText(item.dataset.stopName || "")
      const matches = term.length === 0 || name.includes(term)
      item.hidden = !matches

      const stopId = String(item.dataset.stopId || "")
      const entry = this.markersById.get(stopId)
      if (entry) {
        entry.dot.classList.toggle("is-dimmed", !matches)
        if (matches) visibleStops.push(entry.stop)
      }

      if (matches) visibleCount += 1
    })

    if (this.hasStopCountTarget) {
      this.stopCountTarget.textContent = String(visibleCount)
    }
    if (this.hasEmptyFilterTarget) {
      this.emptyFilterTarget.hidden = visibleCount > 0
    }

    if (this.map && this.mapVisible && visibleStops.length > 0) {
      this.fitStops(visibleStops)
    }
  }

  clearFilter() {
    if (!this.hasFilterInputTarget) return
    this.filterInputTarget.value = ""
    this.filter()
    this.filterInputTarget.focus()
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
    link.dataset.turboFrame = "_top"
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
