# frozen_string_literal: true

# Les « Astuces et variantes » d'une recette : ce qui accompagne la préparation
# sans en être une étape — une cuisson à adapter, un ingrédient de remplacement,
# une variante de garniture.
#
# Un seul champ pour les deux : les recettes importées les écrivent rarement
# ensemble, et toujours brièvement ; une variante y reste lisible sous son
# propre intertitre. Texte libre, facultatif.
class AddTipsToRecipes < ActiveRecord::Migration[8.1]
  def change
    add_column :recipes, :tips, :text
  end
end
