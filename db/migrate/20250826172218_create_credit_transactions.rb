class CreateCreditTransactions < ActiveRecord::Migration[7.2]
  def change
    create_table :credit_transactions, id: :uuid do |t|
      t.references :profile, null: false, foreign_key: true, type: :uuid
      t.references :credit_balance, null: false, foreign_key: true, type: :uuid
      t.integer :amount, null: false
      t.integer :transaction_type, null: false
      t.string :description, null: false
      t.references :bundle_purchase, null: true, foreign_key: true, type: :uuid
      t.references :booking, null: true, foreign_key: true, type: :uuid

      t.timestamps
    end

    add_index :credit_transactions, :transaction_type
    add_index :credit_transactions, :created_at
    add_index :credit_transactions, [ :profile_id, :transaction_type ]
  end
end
