class MigrateExistingBundlePurchasesToCreditBalances < ActiveRecord::Migration[7.2]
  def up
    # Create BundleCreditBalance records for existing completed BundlePurchases
    # that don't already have them

    BundlePurchase.completed.includes(:profile).find_each do |purchase|
      # Skip if BundleCreditBalance already exists
      next if BundleCreditBalance.exists?(bundle_purchase: purchase)

      # Create the BundleCreditBalance record
      BundleCreditBalance.create!(
        profile: purchase.profile,
        bundle_purchase: purchase,
        credits_purchased: purchase.credits_received,
        credits_remaining: purchase.credits_received, # Assume no credits used yet
        purchased_at: purchase.purchased_at
      )

      Rails.logger.info "Created BundleCreditBalance for purchase #{purchase.id}: #{purchase.bundle_name}"
    end

    Rails.logger.info "Migration completed: Migrated existing bundle purchases to credit balances"
  end

  def down
    # Remove BundleCreditBalance records created by this migration
    # We can identify them as ones that have full credits remaining equal to purchased
    BundleCreditBalance.where("credits_remaining = credits_purchased").destroy_all
    Rails.logger.info "Rollback completed: Removed migrated bundle credit balances"
  end
end
