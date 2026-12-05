# frozen_string_literal: true

require "rails_helper"

# « Astuces et variantes » : un texte libre, saisi dans le formulaire recette et
# affiché sur la fiche sous la préparation — seulement quand il est renseigné.
RSpec.describe "Astuces et variantes d'une recette", type: :request do
  let(:admin) { create(:user, admin: true) }
  let(:recipe) { create(:recipe, :with_ingredient) }

  before { sign_in admin }

  it "enregistre les astuces saisies dans le formulaire" do
    patch recipe_path(recipe), params: { recipe: { tips: "Se congèle très bien." } }

    expect(recipe.reload.tips).to eq("Se congèle très bien.")
  end

  it "propose le champ dans le formulaire de la recette" do
    get edit_recipe_path(recipe)

    expect(response.body).to include("Astuces et variantes")
  end

  it "affiche les astuces sur la fiche, paragraphe par paragraphe et échappées" do
    recipe.update!(tips: "Astuces\nSe congèle.\n\nVariantes <b>chèvre</b>")

    get recipe_path(recipe)

    expect(response.body).to include("ASTUCES ET VARIANTES")
    expect(response.body).to include("<p>Astuces\n<br />Se congèle.</p>")
    expect(response.body).to include("Variantes &lt;b&gt;chèvre&lt;/b&gt;")
  end

  it "n'affiche pas la section quand la recette n'a pas d'astuces" do
    get recipe_path(recipe)

    expect(response.body).not_to include("ASTUCES ET VARIANTES")
  end
end
