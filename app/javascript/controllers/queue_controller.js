import { Controller } from "@hotwired/stimulus"

// j and k move between cases. Enter follows the focused link as usual.
export default class extends Controller {
  static targets = ["link"]

  move(event) {
    if (event.metaKey || event.ctrlKey || event.altKey) return
    if (event.target.closest("input, select, textarea, dialog")) return

    const step = { j: 1, k: -1 }[event.key]
    if (!step || this.linkTargets.length === 0) return

    event.preventDefault()
    const current = this.linkTargets.indexOf(document.activeElement)
    const next = current === -1 ? 0 : current + step
    this.linkTargets[Math.max(0, Math.min(next, this.linkTargets.length - 1))].focus()
  }
}
