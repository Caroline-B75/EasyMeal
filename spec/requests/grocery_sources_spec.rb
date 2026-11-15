# frozen_string_literal: true

require "rails_helper"

# D'où vient un article de la liste de courses : une quantité surprend, on veut
# savoir quelles recettes la demandent — et ouvrir celle qui se trompe. Le nom
# de l'article déplie ses recettes ; une recette corrigée se voit aussitôt sur
# la liste.
RSpec.describe "Provenance des articles de la liste de courses", type: :request do
  let(:user) { create(:user) }
  let(:menu) { create(:menu, user: user, status: :active) }
  let(:riz) { create(:ingredient, name: "Riz basmati", unit_group: :mass, base_unit: "g") }

  def recipe_with(name, servings, quantities)
    recipe = build(:recipe, name: name, default_servings: servings)
    quantities.each do |ingredient, quantity|
      recipe.preparations.build(ingredient: ingredient, quantity_base: quantity)
    end
    recipe.tap(&:save!)
  end

  let(:curry) { recipe_with("Curry de poulet", 4, riz => 1000) }
  let(:poke) { recipe_with("Poke bowl", 2, riz => 100) }

  before do
    create(:menu_recipe, menu: menu, recipe: curry, number_of_people: 4, position: 0,
                         meal_type: "dinner", day_of_week: 2)
    create(:menu_recipe, menu: menu, recipe: poke, number_of_people: 2, position: 1, meal_type: "lunch")
    create(:menu_recipe, menu: menu, recipe: poke, number_of_people: 2, position: 2, meal_type: "lunch")
    Groceries::BuildForMenuService.call(menu: menu)
  end

  let(:riz_line) { menu.grocery_items.find_by!(ingredient: riz) }

  describe "la liste de courses" do
    before { sign_in user }

    it "fait du nom d'un article venu de recettes le bouton de son détail" do
      get grocery_menu_path(menu)

      expect(response.body).to include("grocery-item-name--sources")
      expect(response.body).to include(%(aria-controls="grocery_item_#{riz_line.id}_sources"))
    end

    it "détaille chaque recette : lien vers sa fiche, part, quand et pour combien" do
      get grocery_menu_path(menu)

      body = response.body
      expect(body).to include(%(href="#{recipe_path(curry)}"), %(href="#{recipe_path(poke)}"))
      expect(body).to include("Mar · Dîner · 4 pers.", "2 déjs · 2 pers.")
      expect(body).to include("Total sur la liste")
      expect(body).not_to include("corrigé à la main")
    end

    # La ligne vit dans un turbo-frame : sans _top, la fiche s'ouvrirait dedans
    it "ouvre la fiche hors du cadre de la ligne" do
      get grocery_menu_path(menu)

      link = response.body[%r{<a [^>]*href="#{recipe_path(curry)}"[^>]*>}]
      expect(link).to include('data-turbo-frame="_top"')
    end

    it "ajoute au détail ce que la ligne doit aux habituelles" do
      riz_line.add_usual_quantity(200)
      riz_line.save!

      get grocery_menu_path(menu)

      expect(response.body).to include("Tes habituelles")
      expect(response.body).not_to include("corrigé à la main")
    end

    it "dit quand la quantité de la ligne a été corrigée à la main" do
      riz_line.update!(quantity_base: 5000)

      get grocery_menu_path(menu)

      expect(response.body).to include("Total sur la liste, corrigé à la main")
    end

    it "laisse le nom d'un ajout à la main tel quel" do
      create(:grocery_item, menu: menu, name: "Papier cuisson", source: :manual, ingredient: nil)

      get grocery_menu_path(menu)

      expect(response.body.scan("grocery-item-name--sources").size).to eq(1)
    end

    it "apprend le geste par un bandeau, rendu masqué" do
      get grocery_menu_path(menu)

      tip = response.body[%r{<p [^>]*class="grocery-sources-tip"[^>]*>}]
      # L'attribut hidden lui-même, pas le « hidden » de data-morph-keep
      expect(tip).to match(/\shidden(?:="hidden")?(?=[\s>])/)
      expect(response.body).to include("dans quelle(s) recette(s) il est utilisé")
    end

    # Le menu porte déjà les repas du brouillon, que la liste ne reflète pas encore
    it "ne détaille rien pendant qu'un membre retouche le menu" do
      menu.update!(status: :draft)

      get grocery_menu_path(menu)

      expect(response.body).not_to include("grocery-sources")
    end
  end

  describe "une recette corrigée" do
    let(:admin) { create(:user, admin: true) }

    before { sign_in admin }

    def correct_curry(quantity)
      preparation = curry.preparations.first
      patch recipe_path(curry), params: {
        _publish: "1",
        recipe: { preparations_attributes: { "0" => { id: preparation.id, ingredient_id: riz.id,
                                                      quantity_base: quantity } } }
      }
    end

    it "met à jour la liste des menus actifs qui la servent" do
      correct_curry(300)

      expect(response).to redirect_to(recipe_path(curry))
      expect(riz_line.reload.quantity_base).to eq(500)
    end

    it "ne touche à aucune ligne quand rien n'a changé" do
      expect { correct_curry(1000) }.not_to(change { riz_line.reload.updated_at })
    end
  end
end
