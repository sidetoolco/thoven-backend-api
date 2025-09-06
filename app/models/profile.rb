class Profile < ApplicationRecord
  include Instruments

  belongs_to :user
  has_many :students, dependent: :destroy
  has_many :bundles, dependent: :destroy

  # Booking associations
  has_many :bookings_as_teacher, foreign_key: :teacher_profile_id, class_name: "Booking", dependent: :destroy

  # Teacher availability (for teachers)
  has_many :teacher_availabilities, foreign_key: :teacher_profile_id, dependent: :destroy

  # Credit system associations (for parents)
  has_many :bundle_purchases, dependent: :destroy
  has_many :bundle_credit_balances, dependent: :destroy
  has_many :credit_transactions, dependent: :destroy

  # Teacher bundle sales (for teachers)
  has_many :bundle_sales, through: :bundles, source: :bundle_purchases

  # Google Calendar integration
  has_one :google_calendar_integration, as: :calendar_owner, dependent: :destroy

  has_one_attached :profile_picture
  has_one_attached :video_introduction

  # Callbacks
  before_validation :normalize_teaching_availability, if: :teacher?

  # Profile Types
  # 1 = Admin
  # 2 = Parent
  # 3 = Teacher
  ADMIN = 1
  PARENT = 2
  TEACHER = 3

  PROFILE_TYPES = {
    ADMIN => "Admin",
    PARENT => "Parent",
    TEACHER => "Teacher"
  }.freeze

  # Discovery statuses for teachers (using enum)
  enum :discovery, {
    available: 0,
    waitlist: 1,
    hidden: 2
  }

  # Scopes
  scope :teachers, -> { where(profile_type: TEACHER) }
  scope :parents, -> { where(profile_type: PARENT) }
  scope :admins, -> { where(profile_type: ADMIN) }

  # Teacher-specific constants
  VALID_AGE_GROUPS = [ "4-7", "8-11", "12-15", "16+" ].freeze

  # Teacher-specific validations
  with_options if: :teacher? do |teacher|
    teacher.validates :instruments_taught, presence: true
    teacher.validate :instruments_taught_validity
    teacher.validates :age_groups_taught, presence: true
    teacher.validate :age_groups_taught_validity
    teacher.validate :teaching_availability_structure
    teacher.validates :introduction, presence: true
    teacher.validates :teaching_method, presence: true
  end

  validates :profile_type, presence: true, inclusion: { in: PROFILE_TYPES.keys }
  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone_number, format: { with: /\A[\+]?[\d\s\-\(\)]+\z/, message: "is not a valid phone number" }, allow_blank: true
  validates :street_address, :city, :state, :zip_code, presence: true, if: :parent?
  validates :intro_paragraph, length: { maximum: 500 }, allow_blank: true

  # Scopes
  scope :teachers, -> { where(profile_type: TEACHER) }
  scope :parents, -> { where(profile_type: PARENT) }
  scope :admins, -> { where(profile_type: ADMIN) }
  scope :discoverable_teachers, -> { teachers.where.not(discovery: :hidden) }

  def instruments_taught_validity
    return if instruments_taught.blank?
    unless instruments_taught.is_a?(Array)
      errors.add(:instruments_taught, "must be an array")
      return
    end
    invalid = instruments_taught - VALID_INSTRUMENTS
    if invalid.any?
      errors.add(:instruments_taught, "contains invalid instruments: #{invalid.join(', ')}. Valid instruments are: #{VALID_INSTRUMENTS.join(', ')}")
    end
  end

  def age_groups_taught_validity
    return if age_groups_taught.blank?
    unless age_groups_taught.is_a?(Array)
      errors.add(:age_groups_taught, "must be an array")
      return
    end
    invalid = age_groups_taught - VALID_AGE_GROUPS
    if invalid.any?
      errors.add(:age_groups_taught, "contains invalid age groups: #{invalid.join(', ')}. Valid age groups are: #{VALID_AGE_GROUPS.join(', ')}")
    end
  end

  def teaching_availability_structure
    return if teaching_availability.blank?
    unless teaching_availability.is_a?(Array)
      errors.add(:teaching_availability, "must be an array")
      return
    end
    teaching_availability.each_with_index do |slot, idx|
      unless slot.is_a?(Hash)
        errors.add(:teaching_availability, "entry #{idx + 1} must be a hash")
        next
      end
      required_keys = %w[day start_time end_time]
      missing = required_keys - slot.keys
      if missing.any?
        errors.add(:teaching_availability, "entry #{idx + 1} missing keys: #{missing.join(', ')}")
      end
      valid_days = %w[Monday Tuesday Wednesday Thursday Friday Saturday Sunday]
      unless valid_days.include?(slot["day"])
        errors.add(:teaching_availability, "entry #{idx + 1} has invalid day. Must be one of: #{valid_days.join(', ')}")
      end
      time_format = /\A([01]?[0-9]|2[0-3]):[0-5][0-9]\z/
      unless slot["start_time"]&.match?(time_format)
        errors.add(:teaching_availability, "entry #{idx + 1} has invalid start_time format. Use HH:MM (24-hour format)")
      end
      unless slot["end_time"]&.match?(time_format)
        errors.add(:teaching_availability, "entry #{idx + 1} has invalid end_time format. Use HH:MM (24-hour format)")
      end
    end
  end

  def profile_type_name
    PROFILE_TYPES[profile_type]
  end

  def admin?
    profile_type == ADMIN
  end

  def parent?
    profile_type == PARENT
  end

  def teacher?
    profile_type == TEACHER
  end

  # Per-bundle credit management methods (for parents)
  def total_credits_remaining
    return 0 unless parent?
    bundle_credit_balances.sum(:credits_remaining)
  end

  def total_credits_purchased
    return 0 unless parent?
    bundle_credit_balances.sum(:credits_purchased)
  end

  def total_credits_used
    return 0 unless parent?
    bundle_credit_balances.sum { |bcb| bcb.credits_used }
  end

  def bundle_credit_summary
    return [] unless parent?
    bundle_credit_balances.with_remaining_credits.includes(bundle_purchase: :bundle).map do |bcb|
      {
        bundle_name: bcb.bundle_name,
        teacher_name: bcb.teacher_name,
        credits_remaining: bcb.credits_remaining,
        credits_purchased: bcb.credits_purchased,
        percentage_used: bcb.percentage_used,
        purchased_at: bcb.purchased_at
      }
    end
  end

  def has_sufficient_credits_for_teacher?(amount, teacher_profile)
    return false unless parent?

    # Check if parent has sufficient credits from bundles purchased from this specific teacher
    available_credits = bundle_credit_balances
                         .joins(bundle_purchase: :bundle)
                         .where(bundles: { profile_id: teacher_profile.id })
                         .sum(:credits_remaining)

    available_credits >= amount
  end

  private

  def normalize_teaching_availability
    self.teaching_availability = [] if teaching_availability.blank?
  end
end
