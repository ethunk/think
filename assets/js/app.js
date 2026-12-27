import "phoenix_html"
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import {hooks as colocatedHooks} from "phoenix-colocated/think"
import topbar from "../vendor/topbar"

// Custom hooks for academic essay reading experience
const Hooks = {
  ...colocatedHooks,

  // Tracks scroll position for the ultra-thin reading progress hairline
  ReadingProgress: {
    mounted() {
      this.bar = this.el.querySelector(".reading-progress-bar")
      this.onScroll = () => {
        const doc = document.documentElement
        const max = doc.scrollHeight - doc.clientHeight
        const pct = max > 0 ? Math.min(100, Math.max(0, (window.scrollY / max) * 100)) : 0
        if (this.bar) this.bar.style.width = `${pct}%`
      }
      window.addEventListener("scroll", this.onScroll, {passive: true})
      this.onScroll()
    },
    destroyed() {
      window.removeEventListener("scroll", this.onScroll)
    }
  },

  // Highlights the active section inside the sticky Table of Contents
  TocSpy: {
    mounted() {
      this.links = Array.from(this.el.querySelectorAll("a[data-toc-id]"))
      this.targets = this.links
        .map(l => document.getElementById(l.dataset.tocId))
        .filter(Boolean)

      if (this.targets.length === 0) return

      this.setActive = (id) => {
        this.links.forEach(link => {
          const active = link.dataset.tocId === id
          link.setAttribute("aria-current", active ? "true" : "false")
          link.classList.toggle("text-[var(--accent)]", active)
          link.classList.toggle("border-[var(--accent)]", active)
          link.classList.toggle("font-medium", active)
          link.classList.toggle("text-[var(--ink-muted)]", !active)
          link.classList.toggle("border-transparent", !active)
        })
      }

      this.updateActive = () => {
        const atBottom =
          window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 40
        if (atBottom) {
          this.setActive(this.targets[this.targets.length - 1].id)
          return
        }

        const offset = 140
        let current = this.targets[0].id
        for (const target of this.targets) {
          if (target.getBoundingClientRect().top <= offset) {
            current = target.id
          } else {
            break
          }
        }
        this.setActive(current)
      }

      this.ticking = false
      this.onScroll = () => {
        if (this.ticking) return
        this.ticking = true
        window.requestAnimationFrame(() => {
          this.updateActive()
          this.ticking = false
        })
      }

      window.addEventListener("scroll", this.onScroll, {passive: true})
      window.addEventListener("resize", this.onScroll, {passive: true})
      this.updateActive()
    },
    destroyed() {
      window.removeEventListener("scroll", this.onScroll)
      window.removeEventListener("resize", this.onScroll)
    }
  },

  // Shows a subtle scholarly preview popover when hovering/focusing inline footnotes
  // and highlights target note briefly on jump
  FootnotePopover: {
    mounted() {
      this.popover = null
      this.hideTimer = null

      this.showFor = (anchor) => {
        clearTimeout(this.hideTimer)
        const href = anchor.getAttribute("href")
        if (!href || !href.startsWith("#")) return
        const target = document.getElementById(href.slice(1))
        if (!target) return

        this.removePopover()

        const pop = document.createElement("div")
        pop.className = "footnote-popover"
        pop.setAttribute("role", "tooltip")

        const label = document.createElement("span")
        label.className = "footnote-popover-label"
        label.textContent = `Note ${anchor.textContent.trim()}`
        pop.appendChild(label)

        const content = document.createElement("div")
        content.innerHTML = target.innerHTML
        pop.appendChild(content)

        document.body.appendChild(pop)
        this.popover = pop

        const rect = anchor.getBoundingClientRect()
        const popRect = pop.getBoundingClientRect()
        let left = rect.left + rect.width / 2 - popRect.width / 2
        left = Math.max(16, Math.min(window.innerWidth - popRect.width - 16, left))

        let top = rect.top - popRect.height - 10
        if (top < 16) {
          top = rect.bottom + 10
        }

        pop.style.left = `${left}px`
        pop.style.top = `${top}px`

        pop.addEventListener("mouseenter", () => clearTimeout(this.hideTimer))
        pop.addEventListener("mouseleave", () => this.scheduleHide())
      }

      this.scheduleHide = () => {
        clearTimeout(this.hideTimer)
        this.hideTimer = setTimeout(() => this.removePopover(), 160)
      }

      this.removePopover = () => {
        if (this.popover) {
          this.popover.remove()
          this.popover = null
        }
      }

      this.onMouseOver = (e) => {
        const anchor = e.target.closest("a.footnote")
        if (anchor && this.el.contains(anchor)) this.showFor(anchor)
      }

      this.onMouseOut = (e) => {
        const anchor = e.target.closest("a.footnote")
        if (anchor && this.el.contains(anchor)) this.scheduleHide()
      }

      this.onFocusIn = (e) => {
        const anchor = e.target.closest("a.footnote")
        if (anchor && this.el.contains(anchor)) this.showFor(anchor)
      }

      this.onFocusOut = () => this.scheduleHide()

      this.onClick = (e) => {
        const anchor = e.target.closest("a.footnote, a.reversefootnote")
        if (!anchor || !this.el.contains(anchor)) return
        const href = anchor.getAttribute("href")
        if (!href || !href.startsWith("#")) return
        const target = document.getElementById(href.slice(1))
        if (!target) return

        this.removePopover()
        target.classList.remove("footnote-highlight")
        void target.offsetWidth
        target.classList.add("footnote-highlight")
        setTimeout(() => target.classList.remove("footnote-highlight"), 2200)
      }

      this.el.addEventListener("mouseover", this.onMouseOver)
      this.el.addEventListener("mouseout", this.onMouseOut)
      this.el.addEventListener("focusin", this.onFocusIn)
      this.el.addEventListener("focusout", this.onFocusOut)
      this.el.addEventListener("click", this.onClick)
    },
    destroyed() {
      clearTimeout(this.hideTimer)
      this.removePopover()
      this.el.removeEventListener("mouseover", this.onMouseOver)
      this.el.removeEventListener("mouseout", this.onMouseOut)
      this.el.removeEventListener("focusin", this.onFocusIn)
      this.el.removeEventListener("focusout", this.onFocusOut)
      this.el.removeEventListener("click", this.onClick)
    }
  },

  // Copy-to-clipboard button for essay citations
  CopyButton: {
    mounted() {
      this.defaultLabel = this.el.dataset.defaultLabel || "Copy citation"
      this.onClick = async () => {
        const text = this.el.dataset.copyText || ""
        try {
          await navigator.clipboard.writeText(text)
          const labelEl = this.el.querySelector("[data-copy-label]")
          if (labelEl) {
            labelEl.textContent = "Copied"
            setTimeout(() => { labelEl.textContent = this.defaultLabel }, 1800)
          }
        } catch (_err) {
          // Fallback ignored gracefully
        }
      }
      this.el.addEventListener("click", this.onClick)
    },
    destroyed() {
      this.el.removeEventListener("click", this.onClick)
    }
  }
}

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: Hooks,
})

// Show subtle accent progress bar on live navigation
topbar.config({barColors: {0: "#8b3a2b"}, shadowColor: "rgba(0, 0, 0, .18)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(250))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

liveSocket.connect()
window.liveSocket = liveSocket

if (process.env.NODE_ENV === "development") {
  window.addEventListener("phx:live_reload:attached", ({detail: reloader}) => {
    reloader.enableServerLogs()
    window.liveReloader = reloader
  })
}
