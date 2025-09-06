class BundlePurchase < ApplicationRecord
  belongs_to :profile
  belongs_to :bundle
  has_many :bookings, dependent: :nullify
  has_one :bundle_credit_balance, dependent: :destroy

  # Status enum
  enum :status, {
    pending: 0,     # Purchase initiated but payment not confirmed
    completed: 1,   # Payment successful, credits added
    failed: 2,      # Payment failed
    refunded: 3     # Purchase refunded, credits removed
  }

  # Validations
  validates :purchased_at, presence: true
  validates :credits_received, presence: true, numericality: { greater_than: 0 }
  validates :status, presence: true
  validates :amount_paid, presence: true, numericality: { greater_than: 0 }, if: :completed?
  validate :profile_must_be_parent
  validate :bundle_must_belong_to_teacher

  # Callbacks
  before_validation :set_defaults_on_create, on: :create
  after_update :manage_credits, if: :saved_change_to_status?
  after_update :notify_teacher, if: -> { saved_change_to_status? && completed? }

  # Scopes
  scope :by_parent, ->(profile_id) { where(profile_id: profile_id) }
  scope :by_teacher, ->(teacher_profile_id) { joins(:bundle).where(bundles: { profile_id: teacher_profile_id }) }
  scope :recent, -> { order(purchased_at: :desc) }

  # Instance methods
  def parent_profile
    profile
  end

  def teacher_profile
    bundle.profile
  end

  def teacher_name
    "#{teacher_profile.first_name} #{teacher_profile.last_name}"
  end

  def parent_name
    "#{parent_profile.first_name} #{parent_profile.last_name}"
  end

  def bundle_name
    bundle.name
  end

  def status_display
    status.humanize
  end

  def formatted_purchase_date
    purchased_at.strftime("%B %d, %Y at %I:%M %p")
  end

  def total_amount_display
    "$#{amount_paid || bundle.price}"
  end

  private

  def set_defaults_on_create
    self.purchased_at ||= Time.current
    self.credits_received ||= bundle&.credits
    self.amount_paid ||= bundle&.price
    self.status ||= :pending
    self.payment_reference ||= generate_payment_reference
  end

  def profile_must_be_parent
    return unless profile.present?

    unless profile.parent?
      errors.add(:profile, "must be a parent profile")
    end
  end

  def bundle_must_belong_to_teacher
    return unless bundle&.profile.present?

    unless bundle.profile.teacher?
      errors.add(:bundle, "must belong to a teacher profile")
    end
  end

  def manage_credits
    case status
    when "completed"
      # Create bundle-specific credit balance when purchase completes
      bundle_credit_balance = profile.bundle_credit_balances.find_or_create_by(bundle_purchase: self) do |bcb|
        bcb.credits_purchased = credits_received
        bcb.credits_remaining = credits_received
        bcb.purchased_at = purchased_at
      end
    when "refunded"
      # Remove from bundle-specific balance
      bundle_credit_balance = profile.bundle_credit_balances.find_by(bundle_purchase: self)
      if bundle_credit_balance
        bundle_credit_balance.destroy!
      end
    end
  end

  def notify_teacher
    # Will implement notification job later
    Rails.logger.info "Bundle purchased - notifying teacher #{teacher_profile.email} about purchase by #{parent_profile.email}"
  end

  def generate_payment_reference
    "BP_#{Time.current.to_i}_#{SecureRandom.hex(4).upcase}"
  end
end
