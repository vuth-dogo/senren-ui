import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { open: Boolean }

  initialize() {
    this._focusIndex = null
    this._onClick = (event) => { if (!this.element.contains(event.target)) this.close() }
    this._onKey = (event) => { if (event.key === "Escape") this.close() }
  }

  connect() {
    if (this.hasTriggerTarget) this._sync(this.openValue)
    if (this.openValue) this._listen(true)
  }

  disconnect() {
    this._focusIndex = null
    this._listen(false)
  }

  toggle(event) {
    event?.preventDefault()
    this._focusIndex = null
    this.openValue = !this.openValue
  }

  close() {
    this._focusIndex = null
    this.openValue = false
  }

  get _panel() {
    return this.hasMenuTarget ? this.menuTarget : this.hasPanelTarget && this.panelTarget
  }

  openValueChanged(isOpen) {
    if (this._panel) this._panel.hidden = !isOpen
    if (this.constructor.menu) {
      const state = isOpen ? "open" : "closed"
      this.element.dataset.state = state
      if (this.hasTriggerTarget) this.triggerTarget.dataset.state = state
    }
    if (this.hasTriggerTarget) this._sync(isOpen)
    const index = this._focusIndex
    this._focusIndex = null
    if (isOpen && index !== null) this._focus(index)
    this._listen(isOpen)
    if (isOpen) this.dispatch("opened")
  }

  _listen(open) {
    const method = open ? "addEventListener" : "removeEventListener"
    document[method]("click", this._onClick)
    document[method]("keydown", this._onKey)
  }

  _control() {
    const trigger = this.triggerTarget
    const selector = "button, a[href], [role='button']"
    return trigger.matches(selector) ? trigger : trigger.querySelector(selector) || trigger
  }

  _sync(open) {
    const trigger = this.triggerTarget
    const control = this._control()
    const menu = this.constructor.menu
    const state = open ? "open" : "closed"
    control.classList.add("group")
    if (menu) control.dataset.state = state
    control.setAttribute("aria-expanded", String(open))
    if (!control.hasAttribute("aria-haspopup")) control.setAttribute("aria-haspopup", menu ? "menu" : "dialog")
    if (this._panel?.id) this._token(control, "aria-controls", this._panel.id)
    if (control !== trigger) {
      for (const attribute of ["aria-expanded", "aria-controls", "aria-haspopup"]) trigger.removeAttribute(attribute)
      trigger.classList.remove("group")
    }
    if (!control.matches("button, a[href]")) {
      control.setAttribute("role", "button")
      if (!control.hasAttribute("tabindex")) control.setAttribute("tabindex", "0")
    }
    this._token(trigger, "data-action", `keydown->senren--${menu ? "dropdown-menu" : "popover"}#onTriggerKey`)
    const generated = this.hasIndicatorTarget ? this.indicatorTarget : null
    const chevrons = Array.from(trigger.querySelectorAll("[data-senren-chevron]"))
      .filter((chevron) => !chevron.closest("template, noscript"))
    const indicator = chevrons.find((chevron) => chevron !== generated) || generated
    if (generated && indicator !== generated) generated.remove()
    if (indicator && !control.contains(indicator)) control.appendChild(indicator)
    chevrons.forEach((chevron) => { chevron.dataset.state = state })
  }

  _token(node, attr, token) {
    const tokens = new Set((node.getAttribute(attr) || "").split(/\s+/).filter(Boolean))
    tokens.add(token)
    node.setAttribute(attr, [...tokens].join(" "))
  }
}
