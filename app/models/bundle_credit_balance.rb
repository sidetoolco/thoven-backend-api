class BundleCreditBalance < ApplicationRecord
  belongs_to :profile
  belongs_to :bundle_purchase
  has_many :credit_transactions, dependent: :destroy

  # Validations
  validates :credits_remaining, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :credits_purchased, presence: true, numericality: { greater_than: 0 }
  validates :purchased_at, presence: true
  validate :profile_must_be_parent
  validate :credits_remaining_not_exceed_purchased

  # Callbacks
  before_validation :set_defaults_on_create, on: :create

  # Scopes
  scope :with_remaining_credits, -> { where("credits_remaining > 0") }
  scope :exhausted, -> { where(credits_remaining: 0) }
  scope :by_parent, ->(profile_id) { where(profile_id: profile_id) }
  scope :recent, -> { order(purchased_at: :desc) }
  scope :oldest_first, -> { order(purchased_at: :asc) }

  # Instance methods
  def bundle
    bundle_purchase.bundle
  end

  def bundle_name
    bundle.name
  end

  def teacher_name
    "#{bundle.profile.first_name} #{bundle.profile.last_name}"
  end

  def credits_used
    credits_purchased - credits_remaining
  end

  def percentage_used
    return 0 if credits_purchased.zero?
    (credits_used.to_f / credits_purchased * 100).round(1)
  end

  def has_credits?
    credits_remaining > 0
  end

  def exhausted?
    credits_remaining == 0
  end

  def can_deduct?(amount)
    credits_remaining >= amount
  end

  def deduct_credits(amount, description, booking = nil)
    return false unless can_deduct?(amount)

    transaction do
      decrement!(:credits_remaining, amount)
      CreditTransaction.create!(
        profile: profile,
        bundle_credit_balance: self,
        amount: -amount,
        transaction_type: :debit,
        description: description,
        bundle_purchase: bundle_purchase,
        booking: booking
      )
    end
    true
  end

  def display_info
    "#{bundle_name} - #{credits_remaining}/#{credits_purchased} credits remaining"
  end

  private

  def set_defaults_on_create
    if bundle_purchase.present?
      self.credits_purchased ||= bundle_purchase.credits_received
      self.credits_remaining ||= self.credits_purchased
      self.purchased_at ||= bundle_purchase.purchased_at
    end
  end

  def profile_must_be_parent
    return unless profile.present?
    unless profile.parent?
      errors.add(:profile, "must be a parent profile")
    end
  end

  def credits_remaining_not_exceed_purchased
    return unless credits_remaining.present? && credits_purchased.present?
    if credits_remaining > credits_purchased
      errors.add(:credits_remaining, "cannot exceed credits purchased")
    end
  end
end
