import { Controller } from "@hotwired/stimulus"

// senren--dropdown-menu
// Local UI: toggle visibility, close on outside click and Escape, basic arrow nav.
//
// State lives in `openValue`. Actions assign it; openValueChanged performs
// every DOM change and owns the document listeners. Indicator rotation reads
// the actual control's ARIA; legacy data-state attributes remain synchronized.
export default class extends Controller {
  static targets = ["trigger", "menu", "indicator"]
  static values = { open: Boolean }

  initialize() {
    this._pendingFocusIndex = null
    this._onDocClick = this._onDocClick.bind(this)
    this._onKey = this._onKey.bind(this)
  }

  connect() {
    // Value callbacks do not run again on reconnect/Turbo snapshot restoration.
    if (this.hasTriggerTarget) this._syncTrigger(this.openValue)
    if (this.openValue) this._startListening()
  }

  disconnect() {
    this._pendingFocusIndex = null
    this._stopListening()
  }

  toggle(event) {
    event?.preventDefault()
    this._pendingFocusIndex = null
    this.openValue = !this.openValue
  }

  close() {
    this._pendingFocusIndex = null
    this.openValue = false
  }

  onTriggerKey(event) {
    if (["Enter", " ", "ArrowDown", "ArrowUp"].includes(event.key)) {
      event.preventDefault()
      const index = event.key === "ArrowUp" ? this._items().length - 1 : 0
      if (this.openValue && !this.menuTarget.hidden) {
        this._focusItem(index)
        return
      }
      // Stimulus delivers value callbacks asynchronously. Hidden items cannot
      // receive focus; keep the intent until openValueChanged reveals them.
      this._pendingFocusIndex = index
      this.openValue = true
    }
  }

  onItemKey(event) {
    const items = this._items()
    const idx = items.indexOf(document.activeElement)
    if (event.key === "ArrowDown") { event.preventDefault(); this._focusItem((idx + 1) % items.length) }
    if (event.key === "ArrowUp") { event.preventDefault(); this._focusItem((idx - 1 + items.length) % items.length) }
    if (event.key === "Escape") { this.close(); this._triggerControl()?.focus?.() }
  }

  openValueChanged(isOpen) {
    const state = isOpen ? "open" : "closed"

    if (this.hasMenuTarget) this.menuTarget.hidden = !isOpen
    this.element.dataset.state = state

    if (this.hasTriggerTarget) {
      this.triggerTarget.dataset.state = state
      this._syncTrigger(isOpen)
    }

    if (isOpen) {
      if (this._pendingFocusIndex !== null) {
        const index = this._pendingFocusIndex
        this._pendingFocusIndex = null
        this._focusItem(index)
      }
      this._startListening()
      this.dispatch("opened")
      return
    }

    this._pendingFocusIndex = null
    this._stopListening()
  }

  _startListening() {
    // The same bound callbacks are deduplicated by addEventListener.
    document.addEventListener("click", this._onDocClick)
    document.addEventListener("keydown", this._onKey)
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
    control.dataset.state = isOpen ? "open" : "closed"
    control.setAttribute("aria-expanded", String(isOpen))
    if (!control.hasAttribute("aria-haspopup")) control.setAttribute("aria-haspopup", "menu")
    if (this.hasMenuTarget && this.menuTarget.id) {
      const controls = new Set((control.getAttribute("aria-controls") || "").split(/\s+/).filter(Boolean))
      controls.add(this.menuTarget.id)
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
    actions.add("keydown->senren--dropdown-menu#onTriggerKey")
    this.triggerTarget.setAttribute("data-action", [...actions].join(" "))
    // A caller's state icon takes precedence over the generated SVG. Never
    // recreate nodes on connect: cached/moved indicators remain idempotent.
    const generated = this.hasIndicatorTarget ? this.indicatorTarget : null
    // Template contents are detached; noscript is text with scripting enabled.
    // Also ignore inert descendants in programmatically built/legacy DOMs.
    const chevrons = Array.from(this.triggerTarget.querySelectorAll("[data-senren-chevron]"))
      .filter((chevron) => !chevron.closest("template, noscript"))
    const custom = chevrons.find((chevron) => chevron !== generated)
    if (generated && custom) generated.remove()
    const indicator = custom || generated
    if (indicator && !control.contains(indicator)) control.appendChild(indicator)
    chevrons.forEach((chevron) => { chevron.dataset.state = isOpen ? "open" : "closed" })
  }

  _items() {
    return Array.from(this.menuTarget.querySelectorAll('[role="menuitem"]'))
  }

  _focusItem(i) {
    const items = this._items()
    items[i]?.focus()
  }

  _onDocClick(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  _onKey(event) {
    if (event.key === "Escape") this.close()
  }
}
