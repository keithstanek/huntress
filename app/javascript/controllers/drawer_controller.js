import { Controller } from "@hotwired/stimulus"

// The evidence drawer: opens when its frame loads an event.
export default class extends Controller {
  open() {
    if (!this.element.open) this.element.showModal()
  }

  close() {
    this.element.close()
  }

  // It survives page changes (data-turbo-permanent), so close it on real navigation.
  leave(event) {
    if (event.detail.action !== "replace") this.close()
  }

  backdrop(event) {
    if (event.target === this.element) this.close()
  }
}
