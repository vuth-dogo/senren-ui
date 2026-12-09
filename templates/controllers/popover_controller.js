import Popup from "controllers/senren/popup_controller"

export default class extends Popup {
  static targets = ["trigger", "panel", "indicator"]

  onTriggerKey(event) {
    const control = this._control()
    if (control.matches("button") || (control.matches("a[href]") && event.key !== " ")) return
    if (["Enter", " "].includes(event.key)) this.toggle(event)
  }
}
