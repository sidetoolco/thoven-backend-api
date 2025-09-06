class TeacherAvailability < ApplicationRecord
  # Associations
  belongs_to :teacher_profile, class_name: "Profile"
  has_many :bookings, dependent: :restrict_with_exception

  # Status enum
  enum :status, {
    active: 0,      # Available for booking
    paused: 1,      # Temporarily unavailable
    booked: 2,      # Fully booked (max_bookings reached)
    cancelled: 3    # Cancelled by teacher
  }

  # Validations
  validates :start_time, presence: true
  validates :end_time, presence: true
  validates :max_bookings, presence: true, numericality: { greater_than: 0 }
  validates :status, presence: true
  validate :teacher_profile_must_be_teacher
  validate :end_time_after_start_time
  validate :start_time_in_future, on: :create
  validate :no_overlapping_availability, if: :active?
  validate :recurrence_pattern_validity, if: :is_recurring?

  # Scopes
  scope :available_for_booking, -> { where(status: :active) }
  scope :upcoming, -> { where("start_time > ?", Time.current) }
  scope :past, -> { where("end_time < ?", Time.current) }
  scope :in_time_range, ->(start_time, end_time) { where("start_time < ? AND end_time > ?", end_time, start_time) }
  scope :for_teacher, ->(teacher) { where(teacher_profile: teacher) }

  # Callbacks
  after_create :sync_with_google_calendar
  after_update :sync_with_google_calendar, if: :saved_change_to_status?
  after_destroy :remove_from_google_calendar

  # Instance methods
  def duration_minutes
    ((end_time - start_time) / 1.minute).to_i
  end

  def teacher_name
    "#{teacher_profile.first_name} #{teacher_profile.last_name}"
  end

  def available_for_booking?
    active? && current_bookings_count < max_bookings && start_time > Time.current
  end

  def current_bookings_count
    bookings.active.count
  end

  def remaining_slots
    max_bookings - current_bookings_count
  end

  def fully_booked?
    current_bookings_count >= max_bookings
  end

  def mark_as_booked_if_full!
    update!(status: :booked) if fully_booked? && active?
  end

  def mark_as_active_if_available!
    update!(status: :active) if !fully_booked? && booked?
  end

  # Time zone handling
  def start_time_in_zone(time_zone)
    start_time.in_time_zone(time_zone)
  end

  def end_time_in_zone(time_zone)
    end_time.in_time_zone(time_zone)
  end

  # Recurrence handling (for future implementation)
  def generate_recurring_availabilities
    nil unless is_recurring? && recurrence_pattern.present?
    # TODO: Implement recurring availability generation
    # This would create multiple TeacherAvailability records based on pattern
  end

  private

  def teacher_profile_must_be_teacher
    return unless teacher_profile.present?

    unless teacher_profile.teacher?
      errors.add(:teacher_profile, "must be a teacher profile")
    end
  end

  def end_time_after_start_time
    return unless start_time.present? && end_time.present?

    if end_time <= start_time
      errors.add(:end_time, "must be after start time")
    end
  end

  def start_time_in_future
    return unless start_time.present?

    if start_time <= Time.current
      errors.add(:start_time, "must be in the future")
    end
  end

  def no_overlapping_availability
    return unless start_time.present? && end_time.present? && teacher_profile.present?

    overlapping = teacher_profile.teacher_availabilities
                                .where.not(id: id)
                                .active
                                .in_time_range(start_time, end_time)

    if overlapping.exists?
      errors.add(:base, "This time slot overlaps with existing availability")
    end
  end

  def recurrence_pattern_validity
    return unless recurrence_pattern.present?

    required_keys = %w[frequency interval]
    missing_keys = required_keys - recurrence_pattern.keys

    if missing_keys.any?
      errors.add(:recurrence_pattern, "missing required keys: #{missing_keys.join(', ')}")
    end

    valid_frequencies = %w[daily weekly monthly]
    unless valid_frequencies.include?(recurrence_pattern["frequency"])
      errors.add(:recurrence_pattern, "frequency must be one of: #{valid_frequencies.join(', ')}")
    end
  end

  def sync_with_google_calendar
    TeacherAvailabilityCalendarSyncJob.perform_later(self) if active?
  end

  def remove_from_google_calendar
    TeacherAvailabilityCalendarDeleteJob.perform_later(
      teacher_profile.id,
      google_calendar_event_id
    ) if google_calendar_event_id.present?
  end
end
