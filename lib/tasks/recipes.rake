# frozen_string_literal: true

namespace :recipes do
  # Crée des brouillons depuis un fichier JSON de recettes déjà structurées
  # (cf. Recipes::BulkDraftImporter pour le format attendu). Rejouable : les
  # recettes dont le nom existe déjà sont écartées.
  #
  # En production, le fichier se joint à la commande, qui le dépose dans
  # /tmp/uploads :
  #   scalingo --app <app> run --file recettes.json \
  #     "bin/rails 'recipes:import_drafts[/tmp/uploads/recettes.json]'"
  desc "Crée des brouillons de recettes depuis un fichier JSON, sans IA"
  task :import_drafts, [ :path ] => :environment do |_task, args|
    path = args[:path].presence || abort("Usage : bin/rails 'recipes:import_drafts[chemin/vers/recettes.json]'")
    result = Recipes::BulkDraftImporter.call(JSON.parse(File.read(path)))

    puts "#{result.created.size} brouillon(s) créé(s)."
    if result.skipped.any?
      puts "#{result.skipped.size} recette(s) déjà présente(s), écartée(s) : #{result.skipped.join(', ')}"
    end
    result.failed.each { |name, reason| puts "Refusée — #{name} : #{reason}" }
  end
end
