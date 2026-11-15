# frozen_string_literal: true

module Groceries
  # Ce que chaque repas d'un menu demande de chaque ingrédient : la part d'une
  # préparation de recette, mise à l'échelle du nombre de personnes du repas.
  #
  # C'est le calcul dont la liste de courses est faite, et il n'existe qu'ici.
  # Deux lecteurs s'en servent :
  # - Groceries::BuildForMenuService additionne les parts de chaque ingrédient
  #   pour fixer la quantité des lignes générées (#by_ingredient) ;
  # - la liste de courses détaille, sous un article, les recettes d'où vient sa
  #   quantité (#recipe_sources).
  # Les deux lisant les mêmes parts, le détail affiché tombe toujours juste.
  #
  # Lecture seule : rien n'est écrit, rien n'est mémorisé en base. Les repas,
  # leurs recettes et leurs préparations se chargent en une fois (pas de N+1).
  #
  # @example
  #   shares = Groceries::MenuShares.new(menu)
  #   shares.by_ingredient   # => { 12 => [#<Share …>, #<Share …>] }
  #   shares.recipe_sources(12)
  class MenuShares
    # La part d'un ingrédient qu'un repas demande, en unité de base.
    Share = Data.define(:menu_recipe, :ingredient, :quantity_base)

    # Une recette du menu d'où vient un ingrédient : les repas qui la servent —
    # la même recette peut revenir tous les matins — et leur part cumulée.
    RecipeSource = Data.define(:recipe, :menu_recipes, :quantity_base)

    # @param menu [Menu]
    def initialize(menu)
      @menu = menu
    end

    # Les parts du menu, groupées par ingrédient, dans l'ordre où les repas se
    # chargent.
    # @return [Hash<Integer, Array<Share>>]
    def by_ingredient
      @by_ingredient ||= shares.group_by { |share| share.ingredient.id }
    end

    # Les recettes d'où vient un ingrédient, dans l'ordre du menu, chacune avec
    # sa part cumulée.
    # @param ingredient_id [Integer, nil]
    # @return [Array<RecipeSource>] vide si le menu ne demande pas l'ingrédient
    def recipe_sources(ingredient_id)
      by_ingredient.fetch(ingredient_id, [])
                   .group_by { |share| share.menu_recipe.recipe_id }
                   .map { |_recipe_id, recipe_shares| recipe_source(recipe_shares) }
                   .sort_by { |source| source.menu_recipes.first.position }
    end

    private

    # Une part par repas et par préparation de sa recette.
    # @return [Array<Share>]
    def shares
      @menu.menu_recipes
           .includes(recipe: { preparations: :ingredient })
           .flat_map do |menu_recipe|
        factor = menu_recipe.scale_factor

        menu_recipe.recipe.preparations.map do |preparation|
          Share.new(menu_recipe: menu_recipe, ingredient: preparation.ingredient,
                    quantity_base: preparation.quantity_base * factor)
        end
      end
    end

    # @param recipe_shares [Array<Share>] parts d'une même recette
    # @return [RecipeSource]
    def recipe_source(recipe_shares)
      menu_recipes = recipe_shares.map(&:menu_recipe).sort_by(&:position)

      RecipeSource.new(recipe: menu_recipes.first.recipe, menu_recipes: menu_recipes,
                       quantity_base: recipe_shares.sum(0.0, &:quantity_base))
    end
  end
end
