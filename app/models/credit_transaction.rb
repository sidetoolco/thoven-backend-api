class CreditTransaction < ApplicationRecord
  belongs_to :profile
  belongs_to :bundle_purchase, optional: true
  belongs_to :booking, optional: true
  belongs_to :bundle_credit_balance

  # Transaction type enum
  enum :transaction_type, {
    credit: 0,  # Credits added
    debit: 1    # Credits deducted
  }

  # Validations
  validates :amount, presence: true, numericality: true
  validates :transaction_type, presence: true
  validates :description, presence: true
  validate :profile_must_be_parent
  validate :must_have_source_reference

  # Scopes
  scope :recent, -> { order(created_at: :desc) }
  scope :credits_added, -> { where(transaction_type: :credit) }
  scope :credits_deducted, -> { where(transaction_type: :debit) }

  # Instance methods
  def amount_display
    if credit?
      "+#{amount} #{'credit'.pluralize(amount)}"
    else
      "#{amount} #{'credit'.pluralize(amount.abs)}"
    end
  end

  def formatted_date
    created_at.strftime("%B %d, %Y at %I:%M %p")
  end

  def is_bundle_purchase?
    bundle_purchase.present?
  end

  def is_booking_payment?
    booking.present?
  end

  def source_display
    if is_bundle_purchase?
      "Bundle Purchase: #{bundle_purchase.bundle_name}"
    elsif is_booking_payment?
      "Lesson Booking: #{booking.teacher_name}"
    else
      "Manual Transaction"
    end
  end

  private

  def profile_must_be_parent
    return unless profile.present?

    unless profile.parent?
      errors.add(:profile, "must be a parent profile")
    end
  end

  def must_have_source_reference
    if bundle_purchase.blank? && booking.blank? && !description.include?("Manual")
      errors.add(:base, "Transaction must reference a bundle purchase, booking, or be marked as manual")
    end
  end
end
