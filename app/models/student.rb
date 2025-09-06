class Student < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher
  include GlobalEmailUniqueness
  include Instruments

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: self

  belongs_to :profile

  # Booking associations
  has_many :bookings, dependent: :destroy

  # Google Calendar integration
  has_one :google_calendar_integration, as: :calendar_owner, dependent: :destroy

  # Active Storage for profile picture
  has_one_attached :profile_picture

  # Valid instruments are now defined in the Instruments concern

  # Playing level enum
  enum :playing_level, {
    unsure: 0,
    beginner: 1,
    intermediate: 2,
    advanced: 3
  }

  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :profile_id, presence: true

  # New field validations - most are required
  validates :date_of_birth, presence: true, comparison: { less_than: Date.current }
  validates :instruments_of_interest, presence: true
  validates :playing_level, presence: true, inclusion: { in: playing_levels.keys }
  validates :preferred_class_times, presence: true
  validates :time_zone, presence: true
  validate :time_zone_validity

  # Custom validation for preferred_class_times structure
  validate :preferred_class_times_structure

  # Custom validation for instruments_of_interest
  validate :instruments_of_interest_validity

  # Ensure student can only belong to parent profiles
  validate :profile_must_be_parent

  private

  def profile_must_be_parent
    return unless profile

    unless profile.parent?
      errors.add(:profile, "must be a parent profile")
    end
  end

  def time_zone_validity
    return if time_zone.blank?

    unless ActiveSupport::TimeZone[time_zone]
      errors.add(:time_zone, "is not a valid time zone")
    end
  end

  def instruments_of_interest_validity
    return if instruments_of_interest.blank?

    unless instruments_of_interest.is_a?(Array)
      errors.add(:instruments_of_interest, "must be an array")
      return
    end

    invalid_instruments = instruments_of_interest - VALID_INSTRUMENTS
    if invalid_instruments.any?
      errors.add(:instruments_of_interest, "contains invalid instruments: #{invalid_instruments.join(', ')}. Valid instruments are: #{VALID_INSTRUMENTS.join(', ')}")
    end
  end

  def preferred_class_times_structure
    return if preferred_class_times.blank?

    unless preferred_class_times.is_a?(Array)
      errors.add(:preferred_class_times, "must be an array")
      return
    end

    preferred_class_times.each_with_index do |time_slot, index|
      unless time_slot.is_a?(Hash)
        errors.add(:preferred_class_times, "entry #{index + 1} must be a hash")
        next
      end

      required_keys = %w[day start_time end_time]
      missing_keys = required_keys - time_slot.keys

      if missing_keys.any?
        errors.add(:preferred_class_times, "entry #{index + 1} missing keys: #{missing_keys.join(', ')}")
      end

      # Validate day format
      valid_days = %w[Monday Tuesday Wednesday Thursday Friday Saturday Sunday]
      unless valid_days.include?(time_slot["day"])
        errors.add(:preferred_class_times, "entry #{index + 1} has invalid day. Must be one of: #{valid_days.join(', ')}")
      end

      # Validate time format (HH:MM)
      time_format = /\A([01]?[0-9]|2[0-3]):[0-5][0-9]\z/
      unless time_slot["start_time"]&.match?(time_format)
        errors.add(:preferred_class_times, "entry #{index + 1} has invalid start_time format. Use HH:MM (24-hour format)")
      end

      unless time_slot["end_time"]&.match?(time_format)
        errors.add(:preferred_class_times, "entry #{index + 1} has invalid end_time format. Use HH:MM (24-hour format)")
      end
    end
  end
end
