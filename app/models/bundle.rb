class Bundle < ApplicationRecord
  include Instruments

  belongs_to :profile
  has_many :bundle_purchases, dependent: :destroy

  # Constants
  VALID_DURATION_UNITS = %w[minutes hours days weeks months].freeze

  # Validations
  validates :name, presence: true, length: { maximum: 255 }
  validates :duration_value, presence: true, numericality: { greater_than: 0 }
  validates :duration_unit, presence: true, inclusion: { in: VALID_DURATION_UNITS }
  validates :price, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :credits, presence: true, numericality: { greater_than: 0 }
  validates :description, length: { maximum: 1000 }, allow_blank: true

  # Ensure bundle can only belong to teacher profiles
  validate :profile_must_be_teacher
  validate :instruments_must_be_array

  # Serialize instruments as array
  serialize :instruments, coder: JSON

  # Scopes
  scope :by_duration_unit, ->(unit) { where(duration_unit: unit) }
  scope :by_price_range, ->(min, max) { where(price: min..max) }
  scope :by_teacher, ->(profile_id) { where(profile_id: profile_id) }
  scope :by_credits, ->(credits) { where(credits: credits) }
  scope :by_instruments, ->(instruments) {
    return all if instruments.blank?
    instruments_array = Array(instruments)

    # Normalize instruments to internal keys for consistent searching
    normalized_instruments = instruments_array.map do |instrument|
      # Handle both display names and internal keys
      if VALID_INSTRUMENTS.include?(instrument)
        DISPLAY_TO_KEY_MAPPING[instrument] || instrument
      else
        instrument
      end
    end

    # Use JSON search for stored instruments
    conditions = normalized_instruments.map do |instrument|
      "instruments LIKE '%\"#{instrument}\"%'"
    end.join(" OR ")

    where(conditions)
  }
  scope :available_for_purchase, -> { joins(:profile).where(profiles: { profile_type: Profile::TEACHER }) }

  # Instance methods
  def duration_display
    "#{duration_value} #{duration_unit.singularize}"
  end

  def duration_in_minutes
    case duration_unit
    when "minutes"
      duration_value
    when "hours"
      duration_value * 60
    when "days"
      duration_value * 24 * 60
    when "weeks"
      duration_value * 7 * 24 * 60
    when "months"
      duration_value * 30 * 24 * 60 # Approximate
    else
      0
    end
  end

  def teacher_profile
    profile
  end

  def teacher?
    profile.teacher?
  end

  def credits_display
    "#{credits} #{'credit'.pluralize(credits)}"
  end

  def price_per_credit
    return 0 if credits.zero?
    price / credits
  end

  def total_estimated_hours
    duration_in_minutes / 60.0
  end

  def estimated_hours_per_credit
    return 0 if credits.zero?
    total_estimated_hours / credits
  end

  def instruments_list
    instruments || []
  end

  def instruments_display
    return "No instruments specified" if instruments_list.empty?
    display_names = self.class.keys_to_display_names(instruments_list)
    display_names.join(", ")
  end

  def has_instrument?(instrument)
    instruments_list.include?(instrument.to_s)
  end

  def add_instrument(instrument)
    return false if instrument.blank?
    current_instruments = instruments_list
    unless current_instruments.include?(instrument.to_s)
      self.instruments = current_instruments + [ instrument.to_s ]
    end
    true
  end

  def remove_instrument(instrument)
    return false if instrument.blank?
    current_instruments = instruments_list
    self.instruments = current_instruments - [ instrument.to_s ]
    true
  end

  private

  def profile_must_be_teacher
    return unless profile.present?

    unless profile.teacher?
      errors.add(:profile, "must be a teacher profile")
    end
  end

  def instruments_must_be_array
    return if instruments.nil?

    unless instruments.is_a?(Array)
      errors.add(:instruments, "must be an array")
      return
    end

    # Check each instrument is a string
    instruments.each do |instrument|
      unless instrument.is_a?(String)
        errors.add(:instruments, "must contain only strings")
        break
      end
    end

    # Validate instruments against the shared list
    invalid_instruments = instruments - INSTRUMENT_KEYS
    if invalid_instruments.any?
      errors.add(:instruments, "contains invalid instruments: #{invalid_instruments.join(', ')}. Valid instruments are: #{INSTRUMENT_KEYS.join(', ')}")
    end

    # Limit to reasonable number of instruments
    if instruments.length > 10
      errors.add(:instruments, "cannot have more than 10 instruments")
    end
  end
end
