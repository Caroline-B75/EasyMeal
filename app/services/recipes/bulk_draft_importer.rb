# frozen_string_literal: true

module Recipes
  # Crée des brouillons de recettes à partir de recettes déjà structurées
  # (un fichier JSON préparé hors de l'application), sans appeler l'IA.
  #
  # Chaque recette devient un brouillon comme ceux de l'import IA : mêmes champs,
  # même vocabulaire vérifié (DraftBuilder), ingrédients bruts rangés dans
  # ai_raw_data pour que le formulaire de validation les rapproche du catalogue.
  # Toutes restent donc à relire, illustrer et valider sur /recipe_drafts.
  #
  # Rejouable sans risque : une recette dont le nom existe déjà — brouillon ou
  # publiée, à la casse près — est écartée et signalée, jamais dupliquée.
  #
  # Ne lance pas l'estimation des densités manquantes (MissingDensityService)
  # comme le fait ImportJob : elle passe par l'IA, et cet import s'en passe.
  #
  # @example
  #   result = Recipes::BulkDraftImporter.call(JSON.parse(File.read(path)))
  #   result.created # => ["Bretzels maison", ...]
  class BulkDraftImporter
    # Champs repris de chaque recette : ceux que DraftBuilder sait lire.
    RECIPE_FIELDS = %w[
      name description default_servings prep_time_minutes cook_time_minutes
      difficulty diet price meal_types tags appliance instructions tips source_url
    ].freeze

    # Un ingrédient se décrit comme l'IA le rend : c'est le format que lit le
    # panneau de rapprochement du formulaire de validation.
    INGREDIENT_FIELDS = %w[name quantity unit].freeze

    # created/skipped : noms des recettes ; failed : nom => raison du refus.
    Result = Data.define(:created, :skipped, :failed)

    def self.call(entries)
      new(entries).call
    end

    def initialize(entries)
      @entries = Array(entries)
    end

    # @return [Result]
    def call
      created = []
      skipped = []
      failed  = {}

      @entries.each do |entry|
        name = entry["name"].to_s.strip
        next skipped << name if name_taken?(name)

        recipe = DraftBuilder.from_file(draft_data(entry))
        if recipe.save
          created << name
        else
          failed[name] = recipe.errors.full_messages.to_sentence
        end
      end

      Result.new(created:, skipped:, failed:)
    end

    private

    def name_taken?(name)
      name.present? && Recipe.exists?([ "LOWER(name) = ?", name.downcase ])
    end

    def draft_data(entry)
      entry.slice(*RECIPE_FIELDS).merge(
        "ingredients" => Array(entry["ingredients"]).map { |ingredient| ingredient.slice(*INGREDIENT_FIELDS) }
      )
    end
  end
end
