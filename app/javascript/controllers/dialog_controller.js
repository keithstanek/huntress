import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["dialog"]

  open() {
    this.dialogTarget.showModal()
  }

  close() {
    this.dialogTarget.close()
  }

  // Live updates morph the page. Keep an open dialog open through them.
  keepOpen(event) {
    if (event.detail.attributeName === "open") event.preventDefault()
  }

  backdrop(event) {
    if (event.target === this.dialogTarget) this.close()
  }
}
