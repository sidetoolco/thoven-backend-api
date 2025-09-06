class Booking < ApplicationRecord
  # Associations
  belongs_to :student
  belongs_to :teacher_profile, class_name: "Profile"
  belongs_to :bundle_purchase
  belongs_to :teacher_availability

  # Status enum with clear workflow
  enum :status, {
    pending: 0,     # Initial state when parent creates booking
    approved: 1,    # Teacher approved - triggers Google Calendar event
    declined: 2,    # Teacher declined - booking is rejected
    cancelled: 3,   # Cancelled by parent or teacher after approval
    completed: 4    # Lesson completed (future feature)
  }

  # Validations
  validates :scheduled_at, presence: true
  validates :duration_minutes, presence: true, numericality: { greater_than: 0 }
  validates :status, presence: true
  validates :time_zone, presence: true
  validate :scheduled_at_in_future
  validate :teacher_profile_must_be_teacher
  validate :student_must_belong_to_parent_profile
  validate :time_zone_validity
  validate :bundle_purchase_validity
  validate :sufficient_credits_available
  validate :teacher_availability_validity
  validate :booking_within_availability_slot, if: -> { scheduled_at.present? && duration_minutes.present? }

  # Scopes
  scope :pending_approval, -> { where(status: :pending) }
  scope :active, -> { where(status: [ :approved, :pending ]) }
  scope :needs_calendar_sync, -> { where(status: :approved, google_calendar_event_id: nil) }
  scope :upcoming, -> { where("scheduled_at > ?", Time.current) }
  scope :past, -> { where("scheduled_at < ?", Time.current) }

  # Callbacks
  after_update :sync_with_google_calendar, if: :saved_change_to_status?
  after_update :notify_status_change, if: :saved_change_to_status?
  after_update :handle_credit_transactions, if: :saved_change_to_status?
  after_update :update_availability_status, if: :saved_change_to_status?
  after_destroy :update_availability_status_on_destroy

  # Instance methods for status transitions
  def approve!
    update!(status: :approved)
  end

  def decline!(reason = nil, notes = nil)
    update!(
      status: :declined,
      decline_reason: reason,
      teacher_notes: notes
    )
  end

  def cancel!
    update!(status: :cancelled)
  end

  # Status check methods
  def can_be_approved?
    pending?
  end

  def can_be_declined?
    pending?
  end

  def can_be_cancelled?
    pending? || approved?
  end

  def can_be_updated?
    pending? || approved?
  end

  def upcoming?
    scheduled_at > Time.current
  end

  def past?
    scheduled_at < Time.current
  end

  # Convenience methods
  def teacher_name
    "#{teacher_profile.first_name} #{teacher_profile.last_name}"
  end

  def student_name
    "#{student.first_name} #{student.last_name}"
  end

  def duration_display
    if duration_minutes < 60
      "#{duration_minutes} minutes"
    else
      hours = duration_minutes / 60
      remaining_minutes = duration_minutes % 60
      if remaining_minutes > 0
        "#{hours}h #{remaining_minutes}m"
      else
        "#{hours} hour#{'s' if hours > 1}"
      end
    end
  end

  def scheduled_end_time
    scheduled_at + duration_minutes.minutes
  end

  def total_price_cents
    # Bookings cost credits, not direct payment
    # For now, return custom price if set (for special cases)
    price_cents || 0
  end

  def total_price_dollars
    total_price_cents / 100.0 if total_price_cents > 0
  end

  def credits_cost
    # In the future, this will be configurable per teacher/lesson type
    # For now, default to 1 credit per booking
    1
  end

  # Bundle and credit management methods
  def parent_profile
    student.profile
  end

  def bundle
    bundle_purchase&.bundle
  end

  def bundle_credit_balance
    return nil unless bundle_purchase
    parent_profile.bundle_credit_balances.find_by(bundle_purchase: bundle_purchase)
  end

  def credits_deducted?
    # Check if credits were already deducted for this booking
    return false unless bundle_credit_balance
    bundle_credit_balance.credit_transactions.where(booking: self, transaction_type: :debit).exists?
  end

  def deduct_credits_if_required
    return unless bundle_purchase && !credits_deducted?

    balance = bundle_credit_balance
    return unless balance&.can_deduct?(credits_cost)

    balance.deduct_credits(credits_cost, "Lesson approved: #{teacher_name}", self)
  end

  def restore_credits_if_needed
    return unless bundle_purchase && credits_deducted?

    balance = bundle_credit_balance
    return unless balance

    # Add credits back and create a credit transaction
    balance.transaction do
      balance.increment!(:credits_remaining, credits_cost)
      CreditTransaction.create!(
        profile: parent_profile,
        bundle_credit_balance: balance,
        amount: credits_cost,
        transaction_type: :credit,
        description: "Credit restored - Booking cancelled: #{teacher_name}",
        bundle_purchase: bundle_purchase,
        booking: self
      )
    end
  end

  def handle_credit_transactions
    case status
    when "approved"
      deduct_credits_if_required
    when "cancelled", "declined"
      restore_credits_if_needed if status_was_previously_approved?
    end
  end

  def status_was_previously_approved?
    # Check if there are any credit transactions for this booking (meaning it was approved at some point)
    return false unless bundle_credit_balance
    bundle_credit_balance.credit_transactions.where(booking: self, transaction_type: :debit).exists?
  end

  private

  def scheduled_at_in_future
    return unless scheduled_at.present?

    # Allow past dates for completed bookings (they've already happened)
    return if completed?

    if scheduled_at <= Time.current
      errors.add(:scheduled_at, "must be in the future")
    end
  end

  def teacher_profile_must_be_teacher
    return unless teacher_profile.present?

    unless teacher_profile.teacher?
      errors.add(:teacher_profile, "must be a teacher profile")
    end
  end

  def student_must_belong_to_parent_profile
    return unless student.present?

    unless student.profile.parent?
      errors.add(:student, "must belong to a parent profile")
    end
  end

  def time_zone_validity
    return if time_zone.blank?

    begin
      ActiveSupport::TimeZone[time_zone]
    rescue ArgumentError
      errors.add(:time_zone, "is not a valid time zone")
    end
  end

  def sync_with_google_calendar
    GoogleCalendarSyncJob.perform_later(self) if approved?
  end

  def notify_status_change
    BookingStatusNotificationJob.perform_later(self)
  end

  def bundle_purchase_validity
    return unless bundle_purchase

    # Bundle purchase must belong to the student's parent
    unless bundle_purchase.profile == parent_profile
      errors.add(:bundle_purchase, "must belong to the student's parent")
    end

    # Bundle purchase must be for the same teacher
    unless bundle_purchase.bundle.profile == teacher_profile
      errors.add(:bundle_purchase, "must be for the selected teacher")
    end

    # Bundle purchase must be completed
    unless bundle_purchase.completed?
      errors.add(:bundle_purchase, "must be completed")
    end
  end

  def sufficient_credits_available
    return unless bundle_purchase

    balance = bundle_credit_balance
    return unless balance

    unless balance.can_deduct?(credits_cost)
      errors.add(:base, "Insufficient credits available in the selected bundle")
    end
  end

  def teacher_availability_validity
    return unless teacher_availability

    # Availability must belong to the selected teacher
    unless teacher_availability.teacher_profile == teacher_profile
      errors.add(:teacher_availability, "must belong to the selected teacher")
    end

    # Availability must be active and available for booking
    unless teacher_availability.available_for_booking?
      errors.add(:teacher_availability, "is not available for booking")
    end
  end

  def booking_within_availability_slot
    return unless teacher_availability && scheduled_at && duration_minutes

    booking_start = scheduled_at
    booking_end = scheduled_at + duration_minutes.minutes

    # Booking must fit within the availability slot
    unless booking_start >= teacher_availability.start_time && booking_end <= teacher_availability.end_time
      errors.add(:base, "Booking time must be within the available time slot")
    end
  end

  def update_availability_status
    return unless teacher_availability

    case status
    when "approved", "pending"
      teacher_availability.mark_as_booked_if_full!
    when "cancelled", "declined"
      teacher_availability.mark_as_active_if_available!
    end
  rescue => e
    Rails.logger.error "Failed to update availability status: #{e.message}"
  end

  def update_availability_status_on_destroy
    return unless teacher_availability

    teacher_availability.mark_as_active_if_available!
  rescue => e
    Rails.logger.error "Failed to update availability status on destroy: #{e.message}"
  end
end
