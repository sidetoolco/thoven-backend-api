class CreditTransactionSerializer
  include JSONAPI::Serializer

  attributes :amount, :transaction_type, :description, :created_at, :updated_at

  # Computed attributes
  attribute :amount_display do |transaction|
    transaction.amount_display
  end

  attribute :transaction_type_display do |transaction|
    transaction.transaction_type.humanize
  end

  attribute :formatted_date do |transaction|
    transaction.formatted_date
  end

  attribute :is_bundle_purchase do |transaction|
    transaction.is_bundle_purchase?
  end

  attribute :is_booking_payment do |transaction|
    transaction.is_booking_payment?
  end

  attribute :source_display do |transaction|
    transaction.source_display
  end

  # Relationships
  belongs_to :profile, serializer: ProfileSerializer
  belongs_to :credit_balance, serializer: CreditBalanceSerializer
  belongs_to :bundle_purchase, serializer: BundlePurchaseSerializer, if: proc { |record| record.bundle_purchase.present? }
  belongs_to :booking, serializer: BookingSerializer, if: proc { |record| record.booking.present? }
end
