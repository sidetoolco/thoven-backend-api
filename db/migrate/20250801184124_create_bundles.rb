class CreateBundles < ActiveRecord::Migration[7.2]
  def change
    create_table :bundles, id: :uuid do |t|
      t.string :name, null: false
      t.integer :duration_value, null: false
      t.string :duration_unit, null: false
      t.decimal :price, precision: 10, scale: 2, null: false
      t.text :description
      t.references :profile, null: false, foreign_key: true, type: :uuid

      t.timestamps
    end

    add_index :bundles, :duration_unit
    add_index :bundles, :price
  end
end
