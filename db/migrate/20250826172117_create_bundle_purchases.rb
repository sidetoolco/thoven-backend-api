class CreateBundlePurchases < ActiveRecord::Migration[7.2]
  def change
    create_table :bundle_purchases, id: :uuid do |t|
      t.references :profile, null: false, foreign_key: true, type: :uuid
      t.references :bundle, null: false, foreign_key: true, type: :uuid
      t.datetime :purchased_at, null: false
      t.integer :credits_received, null: false
      t.integer :status, null: false, default: 0
      t.string :payment_reference
      t.decimal :amount_paid, precision: 10, scale: 2

      t.timestamps
    end

    add_index :bundle_purchases, :status
    add_index :bundle_purchases, :purchased_at
    add_index :bundle_purchases, [ :profile_id, :status ]
    add_index :bundle_purchases, [ :bundle_id, :status ]
  end
end
