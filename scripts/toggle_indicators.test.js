import { describe, expect, test } from "bun:test"

// Exercise the shipped methods without Stimulus, a DOM, or a browser. Only the
// framework base class is replaced; controller behavior is loaded from source.
async function controller(name) {
  const source = await Bun.file(new URL(`../templates/controllers/${name}_controller.js`, import.meta.url)).text()
  const standalone = source.replace('import { Controller } from "@hotwired/stimulus"', "class Controller {}")
  const module = await import(`data:text/javascript;base64,${btoa(standalone)}`)
  return new module.default()
}

function trigger(expanded) {
  const attributes = new Map([["aria-expanded", String(expanded)]])
  return {
    dataset: {},
    getAttribute: (key) => attributes.get(key),
    setAttribute: (key, value) => attributes.set(key, value),
  }
}

describe("expansion state driving indicator rotation", () => {
  for (const initiallyOpen of [false, true]) {
    test(`collapsible keeps ARIA and panel aligned from open=${initiallyOpen}`, async () => {
      const instance = await controller("collapsible")
      instance.triggerTarget = trigger(initiallyOpen)
      instance.panelTarget = { hidden: !initiallyOpen }

      for (const open of [!initiallyOpen, initiallyOpen, !initiallyOpen]) {
        instance.toggle()
        expect(instance.triggerTarget.getAttribute("aria-expanded")).toBe(String(open))
        expect(instance.panelTarget.hidden).toBe(!open)
      }
    })
  }

  test("combobox ARIA and panel stay aligned without a chevron target", async () => {
    const instance = await controller("combobox")
    instance.buttonTarget = trigger(false)
    instance.panelTarget = { hidden: true }
    instance.hasChevronTarget = false

    for (const open of [true, false, true, false]) {
      instance.setOpenState(open)
      expect(instance.buttonTarget.getAttribute("aria-expanded")).toBe(String(open))
      expect(instance.panelTarget.hidden).toBe(!open)
      expect(instance.buttonTarget.dataset.state).toBe(open ? "open" : "closed")
    }
  })
})
