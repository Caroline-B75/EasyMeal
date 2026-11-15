# frozen_string_literal: true

require "rails_helper"

# Ce que chaque repas d'un menu demande de chaque ingrédient : le calcul dont
# la liste de courses est faite, et que son détail « d'où vient cet article »
# relit.
RSpec.describe Groceries::MenuShares do
  let(:menu) { create(:menu) }
  let(:riz) { create(:ingredient, name: "Riz basmati", base_unit: "g") }
  let(:oignon) { create(:ingredient, name: "Oignon jaune", base_unit: "g") }

  # Recette de `servings` personnes ; ses préparations, en unité de base.
  def recipe_with(name, servings, quantities)
    recipe = build(:recipe, name: name, default_servings: servings)
    quantities.each do |ingredient, quantity|
      recipe.preparations.build(ingredient: ingredient, quantity_base: quantity)
    end
    recipe.tap(&:save!)
  end

  def serve(recipe, people:, position:, meal_type: "dinner", day: nil)
    create(:menu_recipe, menu: menu, recipe: recipe, number_of_people: people,
                         position: position, meal_type: meal_type, day_of_week: day)
  end

  let(:curry) { recipe_with("Curry de poulet", 4, riz => 300, oignon => 100) }
  let(:poke) { recipe_with("Poke bowl", 2, riz => 100) }

  describe "#by_ingredient" do
    it "met chaque part à l'échelle du nombre de personnes du repas" do
      serve(curry, people: 8, position: 0)

      shares = described_class.new(menu).by_ingredient

      expect(shares[riz.id].map(&:quantity_base)).to eq([ 600 ])
      expect(shares[oignon.id].map(&:quantity_base)).to eq([ 200 ])
    end
  end

  describe "#recipe_sources" do
    it "rend les recettes qui demandent l'ingrédient, dans l'ordre du menu, avec leur part" do
      serve(poke, people: 2, position: 1)
      serve(curry, people: 4, position: 0)

      sources = described_class.new(menu).recipe_sources(riz.id)

      expect(sources.map { |source| source.recipe.name }).to eq([ "Curry de poulet", "Poke bowl" ])
      expect(sources.map(&:quantity_base)).to eq([ 300, 100 ])
    end

    it "réunit les repas d'une même recette en une source, leurs parts cumulées" do
      serve(poke, people: 2, position: 0, meal_type: "lunch")
      serve(poke, people: 2, position: 1, meal_type: "lunch")

      sources = described_class.new(menu).recipe_sources(riz.id)

      expect(sources.size).to eq(1)
      expect(sources.first.menu_recipes.size).to eq(2)
      expect(sources.first.quantity_base).to eq(200)
    end

    it "ne rend rien pour un ingrédient que le menu ne demande pas, ni sans ingrédient" do
      serve(poke, people: 2, position: 0)

      shares = described_class.new(menu)

      expect(shares.recipe_sources(oignon.id)).to eq([])
      expect(shares.recipe_sources(nil)).to eq([])
    end
  end
end
