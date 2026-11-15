import { Controller } from "@hotwired/stimulus"

/**
 * D'où vient un article de la liste de courses : le nom de la ligne déplie, et
 * replie, le volet des recettes qui le demandent.
 *
 * Le volet est rendu dans la page : l'ouvrir ne demande rien au serveur, il
 * reste consultable hors ligne. Son état est un état de l'écran — le volet et
 * le nom portent data-morph-keep, un rafraîchissement en direct ne le referme
 * pas (cf. morph_keep.js).
 *
 * Usage (sur l'élément .grocery-item) :
 *   .grocery-item{ data: { controller: "grocery-sources" } }
 *     %button{ "aria-expanded": "false", data: { "grocery-sources-target": "toggle",
 *                                                action: "grocery-sources#toggle" } }
 *     .grocery-sources{ hidden: true, data: { "grocery-sources-target": "panel" } }
 */
export default class extends Controller {
  static targets = ["toggle", "panel"]

  toggle() {
    const open = this.panelTarget.hidden
    this.panelTarget.hidden = !open
    this.toggleTarget.setAttribute("aria-expanded", String(open))
  }
}
