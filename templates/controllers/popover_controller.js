import { Controller } from "@hotwired/stimulus"

// senren--popover
// Toggles a small panel; closes on outside click and Escape.
//
// State lives in `openValue`. Actions assign it; openValueChanged performs
// every DOM change and owns the document listeners, so the open state is
// server-renderable and survives a Turbo morph.
export default class extends Controller {
  static targets = ["trigger", "panel", "indicator"]
  static values = { open: Boolean }

  initialize() {
    this._onDocClick = this._onDocClick.bind(this)
    this._onKey = this._onKey.bind(this)
  }

  disconnect() {
    this._stopListening()
  }

  toggle(event) {
    event?.preventDefault()
    this.openValue = !this.openValue
  }

  close() {
    this.openValue = false
  }

  onTriggerKey(event) {
    // Native buttons/links already generate a click for keyboard activation.
    if (this._triggerControl().matches("button, a[href]")) return
    if (["Enter", " "].includes(event.key)) this.toggle(event)
  }

  openValueChanged(isOpen) {
    if (this.hasPanelTarget) this.panelTarget.hidden = !isOpen
    if (this.hasTriggerTarget) this._syncTrigger(isOpen)

    if (isOpen) {
      document.addEventListener("click", this._onDocClick)
      document.addEventListener("keydown", this._onKey)
      this.dispatch("opened")
      return
    }

    this._stopListening()
  }

  _stopListening() {
    document.removeEventListener("click", this._onDocClick)
    document.removeEventListener("keydown", this._onKey)
  }

  _triggerControl() {
    return this.triggerTarget.matches("button, a[href], [role='button']")
      ? this.triggerTarget
      : this.triggerTarget.querySelector("button, a[href], [role='button']") || this.triggerTarget
  }

  _syncTrigger(isOpen) {
    const control = this._triggerControl()
    control.classList.add("group")
    control.setAttribute("aria-expanded", String(isOpen))
    if (!control.hasAttribute("aria-haspopup")) control.setAttribute("aria-haspopup", "dialog")
    if (this.hasPanelTarget && this.panelTarget.id) {
      const controls = new Set((control.getAttribute("aria-controls") || "").split(/\s+/).filter(Boolean))
      controls.add(this.panelTarget.id)
      control.setAttribute("aria-controls", [...controls].join(" "))
    }
    if (control !== this.triggerTarget) {
      for (const attribute of ["aria-expanded", "aria-controls", "aria-haspopup"]) this.triggerTarget.removeAttribute(attribute)
      this.triggerTarget.classList.remove("group")
    }
    if (!control.matches("button, a[href]")) {
      control.setAttribute("role", "button")
      if (!control.hasAttribute("tabindex")) control.setAttribute("tabindex", "0")
    }
    // Older installed templates may only have a click action on this wrapper.
    const actions = new Set((this.triggerTarget.getAttribute("data-action") || "").split(/\s+/).filter(Boolean))
    actions.add("keydown->senren--popover#onTriggerKey")
    this.triggerTarget.setAttribute("data-action", [...actions].join(" "))
    // Move the server-rendered node, preserving caller HTML and event handlers.
    if (this.hasIndicatorTarget && this.indicatorTarget.parentNode !== control) {
      control.appendChild(this.indicatorTarget)
    }
  }

  _onDocClick(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  _onKey(event) {
    if (event.key === "Escape") this.close()
  }
}
