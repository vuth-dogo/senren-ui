import { afterEach, expect, test } from "bun:test"
import { Application, Controller } from "../test/dummy/app/javascript/vendor/stimulus_lite.js"

const originalDocument = globalThis.document
const originalObserver = globalThis.MutationObserver
afterEach(() => {
  globalThis.document = originalDocument
  globalThis.MutationObserver = originalObserver
})

test("dummy initializes each instance before its initial value callback and connect", () => {
  const events = []
  class Probe extends Controller {
    static values = { open: Boolean }
    initialize() { this.ready = true; events.push("initialize") }
    openValueChanged(open) { events.push(["value", open, this.ready]) }
    connect() { events.push(["connect", this.ready]) }
  }
  const element = {
    getAttribute: () => "true",
    querySelectorAll: () => [],
  }
  globalThis.document = { querySelectorAll: () => [element] }
  globalThis.MutationObserver = class {
    observe() {}
  }
  const application = Object.create(Application.prototype)
  application.instances = []
  application._connect("senren--probe", Probe)
  application._connect("senren--probe", Probe)
  expect(events).toEqual(["initialize", ["value", true, true], ["connect", true]])
  expect(application.instances).toHaveLength(1)
})
