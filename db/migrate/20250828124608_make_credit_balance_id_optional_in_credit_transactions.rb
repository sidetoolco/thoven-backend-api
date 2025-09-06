class MakeCreditBalanceIdOptionalInCreditTransactions < ActiveRecord::Migration[7.2]
  def change
    change_column_null :credit_transactions, :credit_balance_id, true
  end
end
