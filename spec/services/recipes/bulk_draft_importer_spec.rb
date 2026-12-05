# frozen_string_literal: true

require "rails_helper"

RSpec.describe Recipes::BulkDraftImporter do
  let(:entry) do
    {
      "file"              => "Bretzels maison.md",
      "name"              => "Bretzels maison",
      "description"       => "De délicieux bretzels à déguster encore tièdes",
      "default_servings"  => 6,
      "prep_time_minutes" => 35,
      "cook_time_minutes" => 15,
      "difficulty"        => "moyen",
      "diet"              => "vegetarien",
      "price"             => "economique",
      "meal_types"        => %w[snack apero],
      "tags"              => [ "Four" ],
      "instructions"      => "Mélanger la levure.\nEnfourner.",
      "tips"              => "Astuces\nSe congèle très bien.",
      "source_url"        => "https://in-my-cuisine.com/bretzels/",
      "ingredients"       => [ { "name" => "farine", "quantity" => 500, "unit" => "g", "note" => "tamisée" } ]
    }
  end

  before { create(:tag, name: "four", tag_type: :methode_cuisson) }

  describe ".call" do
    it "crée un brouillon complet à partir d'une recette structurée" do
      result = described_class.call([ entry ])

      expect(result.created).to eq([ "Bretzels maison" ])
      recipe = Recipe.draft.find_by!(name: "Bretzels maison")
      expect(recipe).to have_attributes(
        default_servings: 6, prep_time_minutes: 35, cook_time_minutes: 15,
        difficulty: "moyen", diet: "vegetarien", price: "economique",
        meal_types: %w[snack apero], tips: "Astuces\nSe congèle très bien.",
        instructions: "Mélanger la levure.\nEnfourner."
      )
      expect(recipe.tags.map(&:name)).to eq([ "four" ])
    end

    it "garde les ingrédients bruts au format de l'IA, pour le panneau de rapprochement" do
      described_class.call([ entry ])

      expect(Recipe.last.ai_raw_data["ingredients"]).to eq([ { "name" => "farine", "quantity" => 500, "unit" => "g" } ])
      expect(Recipe.last.ai_raw_data).not_to have_key("file")
    end

    it "fait d'une recette avec lien d'origine un import par lien" do
      described_class.call([ entry ])

      expect(Recipe.last).to have_attributes(source_type: "url", source_url: "https://in-my-cuisine.com/bretzels/")
    end

    it "laisse sans source une recette qui n'a pas de lien d'origine" do
      described_class.call([ entry.merge("source_url" => nil) ])

      expect(Recipe.last).to have_attributes(source_type: nil, source_url: nil)
    end

    it "écarte une recette dont le nom existe déjà, à la casse près" do
      create(:recipe, :with_ingredient, name: "BRETZELS MAISON")

      result = described_class.call([ entry ])

      expect(result.skipped).to eq([ "Bretzels maison" ])
      expect(Recipe.draft.count).to eq(0)
    end

    it "n'importe qu'une fois une recette présente deux fois dans le fichier" do
      result = described_class.call([ entry, entry ])

      expect(result.created.size).to eq(1)
      expect(result.skipped).to eq([ "Bretzels maison" ])
    end

    it "ignore les moments et les tags inconnus plutôt que de refuser la recette" do
      described_class.call([ entry.merge("meal_types" => %w[lunch brunch], "tags" => [ "inconnu" ]) ])

      expect(Recipe.last).to have_attributes(meal_types: %w[lunch], tags: [])
    end

    it "signale une recette refusée sans interrompre les suivantes" do
      invalid = entry.merge("name" => "Recette invalide", "prep_time_minutes" => -5)

      result = described_class.call([ invalid, entry ])

      expect(result.failed.keys).to eq([ "Recette invalide" ])
      expect(result.created).to eq([ "Bretzels maison" ])
    end
  end
end
