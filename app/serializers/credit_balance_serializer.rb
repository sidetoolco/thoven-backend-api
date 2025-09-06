class CreditBalanceSerializer
  include JSONAPI::Serializer

  attributes :balance, :created_at, :updated_at

  # Computed attributes
  attribute :balance_display do |credit_balance|
    credit_balance.balance_display
  end

  attribute :has_credits do |credit_balance|
    (credit_balance.balance || 0) > 0
  end

  attribute :can_book_lesson do |credit_balance|
    credit_balance.has_sufficient_credits?(1)
  end

  attribute :total_credits_purchased do |credit_balance|
    credit_balance.total_credits_purchased
  end

  attribute :total_credits_used do |credit_balance|
    credit_balance.total_credits_used
  end

  # Relationships
  belongs_to :profile, serializer: ProfileSerializer
  has_many :credit_transactions, serializer: CreditTransactionSerializer
end
