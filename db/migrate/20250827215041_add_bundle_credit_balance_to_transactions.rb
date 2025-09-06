class AddBundleCreditBalanceToTransactions < ActiveRecord::Migration[7.2]
  def change
    add_reference :credit_transactions, :bundle_credit_balance, null: true, foreign_key: true, type: :uuid
  end
end
