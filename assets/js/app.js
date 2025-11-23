// Findly Now - Main Application JavaScript

import "phoenix_html"
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import topbar from "../vendor/topbar"

let csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")

// Custom LiveView Hooks
let Hooks = {}

// File Upload Hook with Progress
Hooks.FileUpload = {
  mounted() {
    this.el.addEventListener("change", (e) => {
      const files = Array.from(e.target.files)
      console.log("Files selected:", files.length)
      // TODO: Implement presigned upload with progress tracking
    })
  }
}

// Map Hook (Leaflet or Mapbox)
Hooks.Map = {
  mounted() {
    // TODO: Initialize map library
    console.log("Map mounted")
  }
}

// Modal Focus Trap
Hooks.Modal = {
  mounted() {
    // TODO: Implement focus trap for accessibility
    this.el.focus()
  }
}

// Tag Input Hook - Clear input after adding tag
Hooks.TagInput = {
  mounted() {
    const input = this.el.querySelector('input[name="tag"]')
    const addButton = this.el.querySelector('button[data-add-tag]')

    if (!input) return

    // Prevent Enter key from submitting the form
    input.addEventListener("keydown", (e) => {
      if (e.key === "Enter") {
        e.preventDefault()
      }
    })

    // Clear input after Enter key (phx-keyup event)
    this.handleEvent("clear_tag_input", () => {
      input.value = ""
    })

    // Handle Add button click
    if (addButton) {
      addButton.addEventListener("click", (e) => {
        e.preventDefault()
        const tag = input.value.trim()
        if (tag) {
          this.pushEvent("add_tag_from_input", { tag: tag })
        }
      })
    }
  }
}

// Copy to Clipboard Hook
Hooks.CopyToClipboard = {
  mounted() {
    // Listen for server event to copy text
    this.handleEvent("copy_to_clipboard", ({text}) => {
      this.copyToClipboard(text)
    })

    // Also handle direct button clicks if data-text is provided
    if (this.el.dataset.text) {
      this.el.addEventListener("click", (e) => {
        e.preventDefault()
        this.copyToClipboard(this.el.dataset.text)
      })
    }
  },

  copyToClipboard(text) {
    // Modern clipboard API with fallback
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(text)
        .then(() => {
          console.log("Text copied to clipboard")
          // Visual feedback - temporarily change button text
          const originalHTML = this.el.innerHTML
          this.el.innerHTML = '<span class="text-lg">✓</span><span class="ml-2">Copied!</span>'
          setTimeout(() => {
            this.el.innerHTML = originalHTML
          }, 2000)
        })
        .catch(err => {
          console.error("Failed to copy text: ", err)
          this.fallbackCopy(text)
        })
    } else {
      // Fallback for older browsers or non-HTTPS
      this.fallbackCopy(text)
    }
  },

  fallbackCopy(text) {
    const textArea = document.createElement("textarea")
    textArea.value = text
    textArea.style.position = "fixed"
    textArea.style.left = "-999999px"
    textArea.style.top = "-999999px"
    document.body.appendChild(textArea)
    textArea.focus()
    textArea.select()

    try {
      document.execCommand('copy')
      const originalHTML = this.el.innerHTML
      this.el.innerHTML = '<span class="text-lg">✓</span><span class="ml-2">Copied!</span>'
      setTimeout(() => {
        this.el.innerHTML = originalHTML
      }, 2000)
    } catch (err) {
      console.error('Fallback copy failed:', err)
    } finally {
      textArea.remove()
    }
  }
}

// Read-Only Map Display Hook (for post detail pages)
Hooks.PostLocationMap = {
  mounted() {
    // Wait for Google Maps API to load
    if (typeof google === 'undefined' || !google.maps) {
      console.warn("[PostLocationMap] Google Maps API not loaded yet, retrying in 500ms...")
      setTimeout(() => this.mounted(), 500)
      return
    }

    const lat = parseFloat(this.el.dataset.lat)
    const lng = parseFloat(this.el.dataset.lng)

    if (!lat || !lng) {
      console.error("[PostLocationMap] Invalid coordinates:", { lat, lng })
      return
    }

    // Initialize read-only map
    this.map = new google.maps.Map(this.el, {
      center: { lat, lng },
      zoom: 15,
      mapTypeControl: false,
      streetViewControl: false,
      fullscreenControl: true,
      gestureHandling: 'cooperative'
    })

    // Add marker at location
    this.marker = new google.maps.Marker({
      map: this.map,
      position: { lat, lng },
      animation: google.maps.Animation.DROP
    })

    // Trigger resize to ensure proper rendering
    google.maps.event.addListenerOnce(this.map, 'idle', () => {
      google.maps.event.trigger(this.map, 'resize')
      this.map.setCenter({ lat, lng })
    })
  }
}

// Google Maps Location Picker Hook
Hooks.MapPicker = {
  mounted() {
    // Wait for Google Maps API to load
    if (typeof google === 'undefined' || !google.maps) {
      console.warn("[MapPicker] Google Maps API not loaded yet, retrying in 500ms...")
      setTimeout(() => this.mounted(), 500)
      return
    }

    console.log("[MapPicker] Google Maps API loaded successfully")

    const lat = parseFloat(this.el.dataset.lat) || 37.7749
    const lng = parseFloat(this.el.dataset.lng) || -122.4194

    // Initialize map
    const mapContainer = this.el.querySelector("#map-container")
    if (!mapContainer) {
      console.error("[MapPicker] Map container #map-container not found")
      return
    }

    console.log("[MapPicker] Initializing map at", { lat, lng })

    try {
      this.map = new google.maps.Map(mapContainer, {
        center: { lat, lng },
        zoom: 13,
        mapTypeControl: false,
        streetViewControl: false,
        fullscreenControl: false
      })

      // Listen for map errors
      google.maps.event.addListener(this.map, 'tilesloaded', () => {
        console.log("[MapPicker] Map tiles loaded successfully")
      })

      // Trigger resize to ensure proper rendering
      google.maps.event.addListenerOnce(this.map, 'idle', () => {
        console.log("[MapPicker] Map idle, triggering resize")
        google.maps.event.trigger(this.map, 'resize')
        this.map.setCenter({ lat, lng })
      })
    } catch (error) {
      console.error("[MapPicker] Error initializing map:", error)
      return
    }

    // Add marker
    this.marker = new google.maps.Marker({
      map: this.map,
      position: { lat, lng },
      draggable: true,
      animation: google.maps.Animation.DROP
    })

    // Search box for place autocomplete
    const input = this.el.querySelector("#place-search")
    if (input) {
      const searchBox = new google.maps.places.SearchBox(input)

      // Bias search to map bounds
      this.map.addListener("bounds_changed", () => {
        searchBox.setBounds(this.map.getBounds())
      })

      // Listen for place selection
      searchBox.addListener("places_changed", () => {
        const places = searchBox.getPlaces()
        if (places.length === 0) return

        const place = places[0]
        if (!place.geometry || !place.geometry.location) return

        console.log("[MapPicker] Place selected:", place.name)

        // Update marker and map
        this.marker.setPosition(place.geometry.location)
        this.map.setCenter(place.geometry.location)
        this.map.setZoom(15)

        // Trigger resize to ensure proper rendering
        setTimeout(() => {
          google.maps.event.trigger(this.map, 'resize')
          this.map.setCenter(place.geometry.location)
        }, 100)

        // Send to LiveView
        this.pushEvent("location_selected", {
          lat: place.geometry.location.lat(),
          lng: place.geometry.location.lng(),
          address: place.formatted_address || place.name,
          name: place.name || place.formatted_address
        })
      })
    }

    // Click on map to set location
    this.map.addListener("click", (e) => {
      this.marker.setPosition(e.latLng)

      // Reverse geocode to get address
      const geocoder = new google.maps.Geocoder()
      geocoder.geocode({ location: e.latLng }, (results, status) => {
        if (status === "OK" && results[0]) {
          this.pushEvent("location_selected", {
            lat: e.latLng.lat(),
            lng: e.latLng.lng(),
            address: results[0].formatted_address,
            name: results[0].formatted_address
          })
        } else {
          // Fallback if geocoding fails
          this.pushEvent("location_selected", {
            lat: e.latLng.lat(),
            lng: e.latLng.lng(),
            address: `${e.latLng.lat().toFixed(6)}, ${e.latLng.lng().toFixed(6)}`,
            name: "Selected Location"
          })
        }
      })
    })

    // Marker drag
    this.marker.addListener("dragend", (e) => {
      const geocoder = new google.maps.Geocoder()
      geocoder.geocode({ location: e.latLng }, (results, status) => {
        if (status === "OK" && results[0]) {
          this.pushEvent("location_selected", {
            lat: e.latLng.lat(),
            lng: e.latLng.lng(),
            address: results[0].formatted_address,
            name: results[0].formatted_address
          })
        }
      })
    })

    // Get current location button
    const currentLocationBtn = this.el.querySelector("#current-location-btn")
    if (currentLocationBtn) {
      currentLocationBtn.addEventListener("click", () => {
        if (navigator.geolocation) {
          console.log("[MapPicker] Requesting current location...")
          currentLocationBtn.disabled = true
          currentLocationBtn.innerHTML = '<svg class="w-5 h-5 animate-spin" fill="none" stroke="currentColor" viewBox="0 0 24 24"><circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle><path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path></svg>'

          navigator.geolocation.getCurrentPosition(
            (position) => {
              const pos = {
                lat: position.coords.latitude,
                lng: position.coords.longitude
              }

              console.log("[MapPicker] Current location obtained:", pos)

              this.map.setCenter(pos)
              this.marker.setPosition(pos)
              this.map.setZoom(15)

              // Trigger resize to ensure proper rendering
              setTimeout(() => {
                google.maps.event.trigger(this.map, 'resize')
                this.map.setCenter(pos)
              }, 100)

              // Reverse geocode
              const geocoder = new google.maps.Geocoder()
              geocoder.geocode({ location: pos }, (results, status) => {
                if (status === "OK" && results[0]) {
                  console.log("[MapPicker] Reverse geocode successful:", results[0].formatted_address)
                  this.pushEvent("location_selected", {
                    lat: pos.lat,
                    lng: pos.lng,
                    address: results[0].formatted_address,
                    name: "Current Location"
                  })
                } else {
                  console.warn("[MapPicker] Reverse geocode failed:", status)
                }

                currentLocationBtn.disabled = false
                currentLocationBtn.innerHTML = '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17.657 16.657L13.414 20.9a1.998 1.998 0 01-2.827 0l-4.244-4.243a8 8 0 1111.314 0z" /><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 11a3 3 0 11-6 0 3 3 0 016 0z" /></svg>'
              })
            },
            (error) => {
              console.error("[MapPicker] Geolocation error:", error)
              alert("Unable to get your location. Please enable location services.")
              currentLocationBtn.disabled = false
              currentLocationBtn.innerHTML = '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17.657 16.657L13.414 20.9a1.998 1.998 0 01-2.827 0l-4.244-4.243a8 8 0 1111.314 0z" /><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 11a3 3 0 11-6 0 3 3 0 016 0z" /></svg>'
            }
          )
        } else {
          console.error("[MapPicker] Geolocation not supported")
          alert("Geolocation is not supported by your browser.")
        }
      })
    }
  },

  updated() {
    // Update marker if location changes externally
    if (!this.marker || !this.map) return

    const lat = parseFloat(this.el.dataset.lat)
    const lng = parseFloat(this.el.dataset.lng)

    if (lat && lng) {
      const newPos = { lat, lng }
      this.marker.setPosition(newPos)
      this.map.setCenter(newPos)
    }
  }
}

let liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: Hooks
})

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket
