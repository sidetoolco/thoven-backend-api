class CreateCreditBalances < ActiveRecord::Migration[7.2]
  def change
    create_table :credit_balances, id: :uuid do |t|
      t.references :profile, null: false, foreign_key: true, type: :uuid
      t.integer :balance

      t.timestamps
    end
  end
end
