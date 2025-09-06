class RemoveOldCreditBalanceSystem < ActiveRecord::Migration[7.2]
  def change
    # Remove the old credit_balance reference from credit_transactions
    remove_foreign_key :credit_transactions, :credit_balances
    remove_index :credit_transactions, :credit_balance_id
    remove_column :credit_transactions, :credit_balance_id, :uuid

    # Drop the old credit_balances table entirely
    drop_table :credit_balances do |t|
      t.uuid "profile_id", null: false
      t.integer "balance"
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.index [ "profile_id" ], name: "index_credit_balances_on_profile_id"
    end

    # Make bundle_credit_balance_id required instead
    change_column_null :credit_transactions, :bundle_credit_balance_id, false
  end
end
