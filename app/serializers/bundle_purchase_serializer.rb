class BundlePurchaseSerializer
  include JSONAPI::Serializer

  attributes :purchased_at, :credits_received, :status, :payment_reference, :amount_paid, :created_at, :updated_at

  # Computed attributes
  attribute :status_display do |purchase|
    purchase.status_display
  end

  attribute :formatted_purchase_date do |purchase|
    purchase.formatted_purchase_date
  end

  attribute :total_amount_display do |purchase|
    purchase.total_amount_display
  end

  # Relationships
  belongs_to :profile, serializer: ProfileSerializer
  belongs_to :bundle, serializer: BundleSerializer

  # Bundle information
  attribute :bundle_name do |purchase|
    purchase.bundle_name
  end

  attribute :bundle_price do |purchase|
    purchase.bundle.price
  end

  attribute :bundle_credits do |purchase|
    purchase.bundle.credits
  end

  # Teacher information
  attribute :teacher_name do |purchase|
    purchase.teacher_name
  end

  attribute :teacher_email do |purchase|
    purchase.teacher_profile.email
  end

  # Parent information
  attribute :parent_name do |purchase|
    purchase.parent_name
  end

  attribute :parent_email do |purchase|
    purchase.parent_profile.email
  end
end
