import { Controller } from "@hotwired/stimulus"

// A-t-on déjà cliqué sur « Compris » sur cet appareil ? Une seule fois suffit :
// on ne réapprend pas un geste qu'on connaît.
const STORAGE_KEY = "easymeal:grocery-sources-tip-understood"

/**
 * Bandeau en tête de la liste de courses qui apprend le geste « clique sur le
 * nom d'un article pour voir ses recettes » (cf. grocery-sources).
 *
 * Rendu masqué par le serveur, il ne s'affiche qu'au navigateur qui ne l'a pas
 * encore fermé : pas de clignotement chez qui le connaît déjà. Il ne se ferme
 * pour de bon que d'un « Compris » : ouvrir un volet ne le retire pas, il reste
 * là tant qu'on n'a pas dit l'avoir lu.
 *
 * Mémorisé dans le localStorage : une préférence de l'appareil, sans rien en
 * base. S'il est indisponible (navigation privée, stockage bloqué), le bandeau
 * se ferme quand même, pour la visite en cours.
 */
export default class extends Controller {
  connect() {
    if (!this.dismissed) this.element.hidden = false
  }

  dismiss() {
    this.element.hidden = true
    try {
      localStorage.setItem(STORAGE_KEY, "1")
    } catch {
      // Stockage indisponible : le bandeau reviendra à la prochaine visite.
    }
  }

  get dismissed() {
    try {
      return localStorage.getItem(STORAGE_KEY) === "1"
    } catch {
      return false
    }
  }
}
