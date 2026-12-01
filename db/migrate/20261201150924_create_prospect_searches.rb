class CreateProspectSearches < ActiveRecord::Migration[8.0]
  def change
    create_table :prospect_searches do |t|
      t.references :prospect, null: false, foreign_key: { on_delete: :cascade }
      t.string :status, null: false, default: "pending"
      t.string :roles
      t.jsonb :candidates, null: false, default: []
      t.jsonb :warnings, null: false, default: []
      t.jsonb :stats, null: false, default: {}
      t.text :error
      t.datetime :finished_at
      t.timestamps
    end
  end
end
