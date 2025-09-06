class CreateBundleCreditBalances < ActiveRecord::Migration[7.2]
  def change
    create_table :bundle_credit_balances, id: :uuid do |t|
      t.references :profile, null: false, foreign_key: true, type: :uuid
      t.references :bundle_purchase, null: false, foreign_key: true, type: :uuid
      t.integer :credits_remaining, null: false, default: 0
      t.integer :credits_purchased, null: false
      t.datetime :purchased_at, null: false

      t.timestamps
    end

    add_index :bundle_credit_balances, [ :profile_id, :credits_remaining ]
    add_index :bundle_credit_balances, :purchased_at
  end
end
