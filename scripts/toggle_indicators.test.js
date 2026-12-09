import { afterAll, afterEach, describe, expect, test } from "bun:test"
import { mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { pathToFileURL } from "node:url"

// D5 limitation: @hotwired/stimulus, happy-dom and linkedom are unavailable
// in the installed packages. No dependencies added. These method-level tests
// replace only Stimulus's base class and use DOM doubles: real action wiring,
// MutationObserver timing and CSS rendering are not verified here. The
// deferred mode models asynchronous value callbacks and hidden-panel focus.
// Keep relative module imports intact and avoid Bun 1.2.22's data-URL path limit.
const controllerDir = new URL("../templates/controllers/", import.meta.url)
const standaloneDir = mkdtempSync(join(tmpdir(), "senren-controllers-"))
afterAll(() => rmSync(standaloneDir, { recursive: true, force: true }))
for (const file of readdirSync(controllerDir).filter((file) => file.endsWith(".js"))) {
  const source = readFileSync(new URL(file, controllerDir), "utf8")
  const standalone = source
    .replace('import { Controller } from "@hotwired/stimulus"', "class Controller {}")
    .replace('from "controllers/senren/popup_controller"', 'from "./popup_controller.js"')
  writeFileSync(join(standaloneDir, file), standalone)
}

async function controller(name) {
  const module = await import(pathToFileURL(join(standaloneDir, `${name}_controller.js`)).href)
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
  nested = true, indicator = true, controls, initiallyOpen = false, href, deferred = false, itemCount = 0,
  controlTag = "button", tabindex, classes = [], legacy = false, customChevron = false, callerIcon = false, customOutside = false, inertChevron,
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
  const custom = customChevron ? { dataset: {}, parentNode: customOutside ? wrapper : button } : undefined
  const inert = inertChevron ? { dataset: {}, parentNode: { tagName: inertChevron } } : undefined
  const decoration = callerIcon ? { dataset: {}, parentNode: button } : undefined
  const descendants = (node, child) => child && (child.parentNode === node || (node === wrapper && child.parentNode === button))
  for (const chevron of [icon, custom, inert].filter(Boolean)) {
    chevron.closest = () => chevron === inert ? inert.parentNode : null
  }
  if (icon) icon.remove = () => { icon.parentNode = null; instance.hasIndicatorTarget = false }

  const panel = { id: `${name}-panel`, hidden: true, querySelectorAll: () => [] }
  const items = Array.from({ length: itemCount }, () => ({
    focus() { if (!panel.hidden) document.activeElement = this },
  }))
  panel.querySelectorAll = (selector) => selector === '[role="menuitem"]' ? items : []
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
    node.querySelector = (selector) => selector.includes("button") && nested ? button : node.querySelectorAll(selector)[0] || null
    node.querySelectorAll = (selector) => {
      if (selector === "[data-senren-chevron]") return [inert, custom, icon].filter((child) => (child === inert && inert !== undefined) || descendants(node, child))
      if (selector === "[data-senren-indicator]") return descendants(node, icon) ? [icon] : []
      return []
    }
    node.appendChild = (child) => { child.parentNode = node }
    node.contains = (child) => child === node || Boolean(descendants(node, child))
    node.focus = () => { document.activeElement = node }
  }
  if (nested && controlTag !== "button") button.setAttribute("role", "button")
  if (href !== undefined) button.setAttribute("href", href)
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
  let callbackQueued = false
  Object.defineProperty(instance, "openValue", {
    get: () => open,
    set(value) {
      if (value === open) return
      open = value
      if (!deferred) instance.openValueChanged(value)
      else if (!callbackQueued) {
        callbackQueued = true
        queueMicrotask(() => {
          callbackQueued = false
          instance.openValueChanged(open)
        })
      }
    },
  })
  // Match Stimulus: initialize, initial value callback, then connect.
  instance.initialize?.()
  instance.openValueChanged(open)
  instance.connect?.()
  return { instance, wrapper, button, icon, panel, listeners, events, custom, decoration, inert, items }
}

describe("dropdown keyboard focus with deferred value callbacks", () => {
  for (const nested of [true, false]) {
    for (const [key, index] of [["Enter", 0], [" ", 0], ["ArrowDown", 0], ["ArrowUp", 2]]) {
      test(`${nested ? "button" : "text"} trigger ${JSON.stringify(key)} focuses item ${index} after revealing the menu`, async () => {
        const { instance, button, panel, items } = await popup("dropdown_menu", { nested, deferred: true, itemCount: 3 })
        button.focus()
        let prevented = false
        instance.onTriggerKey({ key, preventDefault() { prevented = true } })
        expect(prevented).toBe(true)
        expect(panel.hidden).toBe(true)
        expect(document.activeElement).toBe(button)
        await Promise.resolve()
        expect(panel.hidden).toBe(false)
        expect(document.activeElement).toBe(items[index])
      })
    }
  }

  for (const [key, index] of [["Enter", 0], [" ", 0], ["ArrowDown", 0], ["ArrowUp", 2]]) {
    test(`already-open menu ${JSON.stringify(key)} focuses item ${index} without another callback`, async () => {
      const { instance, button, items, events } = await popup("dropdown_menu", { initiallyOpen: true, deferred: true, itemCount: 3 })
      button.focus()
      instance.onTriggerKey({ key, preventDefault() {} })
      expect(document.activeElement).toBe(items[index])
      await Promise.resolve()
      expect(document.activeElement).toBe(items[index])
      expect(events).toEqual(["opened"])
    })
  }

  test("a second key before the callback keeps its focus intent until the menu is visible", async () => {
    const { instance, button, items } = await popup("dropdown_menu", { deferred: true, itemCount: 3 })
    button.focus()
    instance.onTriggerKey({ key: "ArrowDown", preventDefault() {} })
    instance.onTriggerKey({ key: "ArrowUp", preventDefault() {} })
    await Promise.resolve()
    expect(document.activeElement).toBe(items[2])
  })

  for (const close of ["close", "toggle"]) {
    test(`${close} cancels pending keyboard focus before a subsequent mouse open`, async () => {
      const { instance, button, panel } = await popup("dropdown_menu", { deferred: true, itemCount: 3 })
      button.focus()
      instance.onTriggerKey({ key: "Enter", preventDefault() {} })
      instance[close]()
      instance.toggle()
      await Promise.resolve()
      expect(panel.hidden).toBe(false)
      expect(document.activeElement).toBe(button)
    })
  }

  for (const name of ["dropdown_menu", "popover"]) {
    test(`${name} mouse opening preserves trigger focus`, async () => {
      const { instance, button, panel } = await popup(name, { deferred: true, itemCount: 3 })
      button.focus()
      instance.toggle({ preventDefault() {} })
      await Promise.resolve()
      expect(panel.hidden).toBe(false)
      expect(document.activeElement).toBe(button)
    })
  }
})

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

    test(`${name} preserves a decorative caller icon inside the same button`, async () => {
      const { instance, button, icon, decoration } = await popup(name, { callerIcon: true })
      instance.toggle()
      expect(decoration.parentNode).toBe(button)
      expect(decoration.dataset.state).toBeUndefined()
      expect(icon.parentNode).toBe(button)
    })

    test(`${name} reuses a caller data-senren-chevron without a generated duplicate`, async () => {
      const { instance, button, icon, custom, wrapper } = await popup(name, { customChevron: true })
      expect(icon.parentNode).toBeNull()
      expect(custom.parentNode).toBe(button)
      expect(custom.dataset.state).toBe("closed")
      for (const state of ["open", "closed"]) {
        instance.toggle()
        expect(custom.dataset.state).toBe(state)
      }
      instance.disconnect()
      instance.connect?.()
      expect(wrapper.querySelectorAll("[data-senren-chevron]")).toEqual([custom])
    })

    for (const inertChevron of ["noscript", "template"]) {
      test(`${name} ignores ${inertChevron} chevrons across reconnects`, async () => {
        const { instance, button, icon, inert, wrapper } = await popup(name, { inertChevron })
        for (let i = 0; i < 3; i++) {
          expect(icon.parentNode).toBe(button)
          expect(inert.parentNode.tagName).toBe(inertChevron)
          const usable = wrapper.querySelectorAll("[data-senren-chevron]").filter((node) => !node.closest("template, noscript"))
          expect(usable).toEqual([icon])
          instance.toggle()
          instance.disconnect()
          instance.connect()
        }
      })
    }

    test(`${name} moves a sibling caller chevron inside the same caller button`, async () => {
      const { button, custom } = await popup(name, { indicator: false, customChevron: true, customOutside: true })
      expect(custom.parentNode).toBe(button)
    })

    test(`${name} keeps caller-chevron state when the server omits the generated glyph`, async () => {
      const { instance, button, custom, panel } = await popup(name, { indicator: false, customChevron: true })
      expect(custom.dataset.state).toBe("closed")
      instance.toggle()
      expect(custom.dataset.state).toBe("open")
      expect(button.getAttribute("aria-expanded")).toBe("true")
      expect(button.getAttribute("aria-controls")).toBe(panel.id)
      instance.disconnect()
      instance.connect?.()
      expect(custom.parentNode).toBe(button)
    })

    test(`${name} reconnects while open and restores outside-click/Escape listeners once`, async () => {
      const { instance, button, panel, events, listeners, wrapper } = await popup(name)
      instance.toggle()
      for (let i = 0; i < 3; i++) {
        instance.disconnect()
        instance.connect?.()
        instance.connect?.()
        expect(listeners.get("click").size).toBe(1)
        expect(listeners.get("keydown").size).toBe(1)
        expect(wrapper.querySelectorAll("[data-senren-chevron]")).toHaveLength(1)
        expect(button.getAttribute("aria-controls")).toBe(panel.id)
      }
      expect(events).toEqual(["opened"])
      listeners.get("keydown").forEach((fn) => fn({ key: "Escape" }))
      expect(panel.hidden).toBe(true)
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
        if (name === "popover") {
          instance.onTriggerKey({ key, preventDefault() {} })
          expect(panel.hidden).toBe(true)
        } else instance.close()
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

describe("popover anchor role=button keyboard activation", () => {
  for (const href of ["#details", undefined]) {
    test(`anchor ${href === undefined ? "without href" : "with href"} toggles on Space and Enter exactly once`, async () => {
      const { instance, button, panel, events } = await popup("popover", { controlTag: "a", href })
      for (const key of [" ", "Enter"]) {
        let prevented = false
        const event = { key, preventDefault() { prevented = true } }
        instance.onTriggerKey(event)
        // Links have native Enter activation, but no native Space activation.
        const nativeEnter = key === "Enter" && href !== undefined
        expect(prevented).toBe(!nativeEnter)
        if (nativeEnter && !prevented) instance.toggle({ preventDefault() {} })
        expect(panel.hidden).toBe(false)
        expect(button.getAttribute("aria-expanded")).toBe("true")
        expect(events).toHaveLength(key === " " ? 1 : 2)
        instance.close()
        expect(panel.hidden).toBe(true)
      }
    })
  }

  test("a link leaves Enter to one native click", async () => {
    const { instance, panel, events } = await popup("popover", { controlTag: "a", href: "#details" })
    let prevented = false
    instance.onTriggerKey({ key: "Enter", preventDefault() { prevented = true } })
    expect(prevented).toBe(false)
    expect(panel.hidden).toBe(true)
    instance.toggle({ preventDefault() {} })
    expect(panel.hidden).toBe(false)
    expect(events).toEqual(["opened"])
  })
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
