class AddBundlePurchaseToBookings < ActiveRecord::Migration[7.2]
  def change
    add_reference :bookings, :bundle_purchase, null: true, foreign_key: true, type: :uuid
  end
end
