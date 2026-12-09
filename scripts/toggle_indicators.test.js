import { afterEach, describe, expect, test } from "bun:test"

// Exercise the shipped methods without Stimulus, a DOM, or a browser. Only the
// framework base class is replaced; controller behavior is loaded from source.
async function controller(name) {
  const source = await Bun.file(new URL(`../templates/controllers/${name}_controller.js`, import.meta.url)).text()
  const standalone = source.replace('import { Controller } from "@hotwired/stimulus"', "class Controller {}")
  const module = await import(`data:text/javascript;base64,${Buffer.from(standalone).toString("base64")}`)
  return new module.default()
}

function trigger(expanded) {
  const attributes = new Map(expanded === undefined ? [] : [["aria-expanded", String(expanded)]])
  return {
    dataset: {},
    getAttribute: (key) => attributes.get(key),
    setAttribute: (key, value) => attributes.set(key, value),
  }
}

function classList(initial = []) {
  const classes = new Set(initial)
  return {
    contains: (name) => classes.has(name),
    add: (...names) => names.forEach((name) => classes.add(name)),
    remove: (...names) => names.forEach((name) => classes.delete(name)),
    toggle(name, force = !classes.has(name)) {
      if (force) classes.add(name)
      else classes.delete(name)
      return force
    },
  }
}

const originalDocument = globalThis.document
afterEach(() => { globalThis.document = originalDocument })

async function popup(name, {
  nested = true, indicator = true, controls, initiallyOpen = false,
  controlTag = "button", tabindex, classes = [], legacy = false,
} = {}) {
  const listeners = new Map()
  globalThis.document = {
    addEventListener(type, listener) {
      if (!listeners.has(type)) listeners.set(type, new Set())
      listeners.get(type).add(listener)
    },
    removeEventListener(type, listener) { listeners.get(type)?.delete(listener) },
  }
  const instance = await controller(name)
  const wrapper = trigger(false)
  const button = nested ? trigger(undefined) : wrapper
  const icon = indicator ? { dataset: {}, parentNode: wrapper } : undefined
  const panel = { id: `${name}-panel`, hidden: true, querySelectorAll: () => [] }
  for (const node of new Set([wrapper, button])) {
    node.classList = classList(node === button ? classes : [])
    node.removeAttribute = (key) => node.setAttribute(key, undefined)
    node.hasAttribute = (key) => node.getAttribute(key) !== undefined
    node.matches = (selector) => selector.split(",").some((part) => {
      const name = part.trim()
      const tag = node === button && nested ? controlTag : "div"
      if (name === "[role='button']") return node.getAttribute("role") === "button"
      if (name === "a[href]") return tag === "a" && node.hasAttribute("href")
      return name === tag
    })
    node.querySelector = () => nested ? button : null
    node.querySelectorAll = () => icon ? [icon] : []
    node.appendChild = (child) => { child.parentNode = node }
    node.focus = () => {}
  }
  if (nested && controlTag !== "button") button.setAttribute("role", "button")
  if (tabindex !== undefined) button.setAttribute("tabindex", tabindex)
  if (controls) button.setAttribute("aria-controls", controls)
  wrapper.setAttribute("aria-controls", panel.id)
  wrapper.setAttribute("data-action", `click->senren--${name.replaceAll("_", "-")}#toggle`)
  if (!legacy) wrapper.setAttribute("data-action", `${wrapper.getAttribute("data-action")} keydown->senren--${name.replaceAll("_", "-")}#onTriggerKey`)
  instance.triggerTarget = wrapper
  instance.hasTriggerTarget = true
  instance.indicatorTarget = icon
  instance.hasIndicatorTarget = indicator
  instance.panelTarget = instance.menuTarget = panel
  instance.hasPanelTarget = instance.hasMenuTarget = true
  instance.element = { dataset: {}, contains: (target) => target === button || target === wrapper }
  const events = []
  instance.dispatch = (event) => events.push(event)
  let open = initiallyOpen
  Object.defineProperty(instance, "openValue", {
    get: () => open,
    set(value) { open = value; instance.openValueChanged(value) },
  })
  // Match Stimulus: initialize, initial value callback, then connect.
  instance.initialize?.()
  instance.openValueChanged(open)
  instance.connect?.()
  return { instance, wrapper, button, icon, panel, listeners, events }
}

describe("popup indicators and interactive trigger ARIA", () => {
  for (const name of ["popover", "dropdown_menu"]) {
    test(`${name} puts the indicator and state on the caller button`, async () => {
      const { instance, wrapper, button, icon, panel } = await popup(name)
      expect(button.getAttribute("aria-expanded")).toBe("false")
      expect(button.getAttribute("aria-controls")).toBe(panel.id)
      expect(button.classList.contains("group")).toBe(true)
      expect(icon.parentNode).toBe(button)
      expect(wrapper.getAttribute("aria-expanded")).toBeUndefined()

      for (const open of [true, false, true, false]) {
        instance.toggle({ preventDefault() {} })
        expect(button.getAttribute("aria-expanded")).toBe(String(open))
        expect(panel.hidden).toBe(!open)
        expect(icon.parentNode).toBe(button)
      }
      instance.disconnect()
      instance.openValueChanged(instance.openValue)
      instance.connect?.()
      expect(icon.parentNode).toBe(button)
      expect(button.classList.contains("group")).toBe(true)
    })

    test(`${name} updates nested-button ARIA on Escape, outside click, and close`, async () => {
      const { instance, button, panel, listeners } = await popup(name)
      for (const close of [
        () => listeners.get("keydown").forEach((fn) => fn({ key: "Escape" })),
        () => listeners.get("click").forEach((fn) => fn({ target: {} })),
        () => instance.close(),
      ]) {
        instance.toggle()
        expect(button.getAttribute("aria-expanded")).toBe("true")
        expect(panel.hidden).toBe(false)
        listeners.get("click").forEach((fn) => fn({ target: button }))
        expect(panel.hidden).toBe(false)
        close()
        expect(button.getAttribute("aria-expanded")).toBe("false")
        expect(panel.hidden).toBe(true)
        expect(listeners.get("click").size).toBe(0)
        expect(listeners.get("keydown").size).toBe(0)
      }
    })

    test(`${name} makes a text-only wrapper keyboard accessible`, async () => {
      const { instance, wrapper, icon, panel } = await popup(name, { nested: false })
      expect(wrapper.getAttribute("role")).toBe("button")
      expect(wrapper.getAttribute("tabindex")).toBe("0")
      expect(wrapper.classList.contains("group")).toBe(true)
      expect(icon.parentNode).toBe(wrapper)
      for (const key of ["Enter", " "]) {
        instance.onTriggerKey({ key, preventDefault() {} })
        expect(wrapper.getAttribute("aria-expanded")).toBe("true")
        expect(panel.hidden).toBe(false)
        instance.close()
      }
    })

    test(`${name} handles opt-out or legacy markup and preserves caller aria-controls`, async () => {
      const { instance, button, panel } = await popup(name, { indicator: false, controls: "caller-panel" })
      for (const open of [true, false, true]) {
        instance.toggle()
        expect(button.getAttribute("aria-expanded")).toBe(String(open))
        expect(button.getAttribute("aria-controls")).toBe(`caller-panel ${panel.id}`)
        expect(panel.hidden).toBe(!open)
      }
      instance.disconnect()
    })

    test(`${name} initializes open state once before connect and owns one set of listeners`, async () => {
      const { instance, events, listeners, button, panel } = await popup(name, { initiallyOpen: true })
      expect(events).toEqual(["opened"])
      expect(button.getAttribute("aria-expanded")).toBe("true")
      expect(panel.hidden).toBe(false)
      expect(listeners.get("click").size).toBe(1)
      expect(listeners.get("keydown").size).toBe(1)
      listeners.get("keydown").forEach((fn) => fn({ key: "Escape" }))
      expect(panel.hidden).toBe(true)
      instance.toggle()
      expect(events).toEqual(["opened", "opened"])
    })

    test(`${name} preserves caller display, alignment and spacing classes`, async () => {
      const { button } = await popup(name, { classes: ["grid", "items-end", "gap-0"] })
      for (const name of ["grid", "items-end", "gap-0", "group"]) expect(button.classList.contains(name)).toBe(true)
      for (const name of ["inline-flex", "items-center", "gap-2"]) expect(button.classList.contains(name)).toBe(false)
    })

    for (const controlTag of ["span", "a"]) {
      test(`${name} supports keyboard activation of nested ${controlTag} role=button`, async () => {
        const { instance, button, panel } = await popup(name, { controlTag })
        expect(button.getAttribute("tabindex")).toBe("0")
        instance.onTriggerKey({ key: "Enter", preventDefault() {} })
        expect(panel.hidden).toBe(false)
        expect(button.getAttribute("aria-expanded")).toBe("true")
      })
    }

    test(`${name} preserves caller tabindex and adds the legacy keyboard action only once`, async () => {
      const { instance, button, wrapper } = await popup(name, { controlTag: "span", tabindex: "-1", legacy: true })
      expect(button.getAttribute("tabindex")).toBe("-1")
      const action = `keydown->senren--${name.replaceAll("_", "-")}#onTriggerKey`
      expect(wrapper.getAttribute("data-action").split(/\s+/).filter((token) => token === action)).toHaveLength(1)
      instance.openValueChanged(false)
      instance.connect?.()
      expect(wrapper.getAttribute("data-action").split(/\s+/).filter((token) => token === action)).toHaveLength(1)
    })
  }
})

describe("sidebar indicator state", () => {
  for (const compact of [false, true]) {
    test(`sidebar ARIA follows repeated width toggles from compact=${compact}`, async () => {
      const instance = await controller("sidebar")
      instance.element = { classList: classList([compact ? "w-20" : "w-64"]) }
      instance.toggleButtonTarget = trigger(compact)
      instance.hasToggleButtonTarget = true
      instance.linkTargets = instance.linkLabelTargets = instance.linkInitialTargets = []
      instance.connect()
      expect(instance.toggleButtonTarget.getAttribute("aria-expanded")).toBe(String(!compact))
      for (const expanded of [compact, !compact, compact, !compact]) {
        instance.toggle()
        expect(instance.toggleButtonTarget.getAttribute("aria-expanded")).toBe(String(expanded))
        expect(instance.element.classList.contains("w-64")).toBe(expanded)
        expect(instance.element.classList.contains("w-20")).toBe(!expanded)
      }
    })
  }
})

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
