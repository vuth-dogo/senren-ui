import Popup from "controllers/senren/popup_controller"

export default class extends Popup {
  static targets = ["trigger", "menu", "indicator"]
  static menu = true

  onTriggerKey(event) {
    if (["Enter", " ", "ArrowDown", "ArrowUp"].includes(event.key)) {
      event.preventDefault()
      const index = event.key === "ArrowUp" ? this._items().length - 1 : 0
      if (this.openValue && !this.menuTarget.hidden) {
        this._focus(index)
        return
      }
      this._focusIndex = index
      this.openValue = true
    }
  }

  onItemKey(event) {
    const items = this._items()
    const idx = items.indexOf(document.activeElement)
    if (["ArrowDown", "ArrowUp"].includes(event.key)) {
      event.preventDefault()
      this._focus((idx + (event.key === "ArrowDown" ? 1 : items.length - 1)) % items.length)
    }
    if (event.key === "Escape") { this.close(); this._control()?.focus?.() }
  }

  _items() {
    return [...this.menuTarget.querySelectorAll('[role="menuitem"]')]
  }

  _focus(i) {
    this._items()[i]?.focus()
  }
}
