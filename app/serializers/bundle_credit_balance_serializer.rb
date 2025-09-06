class BundleCreditBalanceSerializer
  include JSONAPI::Serializer

  attributes :credits_remaining, :credits_purchased, :purchased_at, :created_at, :updated_at

  # Computed attributes
  attribute :credits_used do |balance|
    balance.credits_used
  end

  attribute :percentage_used do |balance|
    balance.percentage_used
  end

  attribute :has_credits do |balance|
    balance.has_credits?
  end

  attribute :exhausted do |balance|
    balance.exhausted?
  end

  attribute :bundle_name do |balance|
    balance.bundle_name
  end

  attribute :teacher_name do |balance|
    balance.teacher_name
  end

  attribute :display_info do |balance|
    balance.display_info
  end

  # Relationships
  belongs_to :profile, serializer: ProfileSerializer
  belongs_to :bundle_purchase, serializer: BundlePurchaseSerializer

  # Bundle information through bundle_purchase
  attribute :bundle_id do |balance|
    balance.bundle.id
  end

  attribute :bundle_price do |balance|
    balance.bundle.price
  end

  attribute :teacher_profile_id do |balance|
    balance.bundle.profile_id
  end
end
