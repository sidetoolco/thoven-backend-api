class GoogleCalendarIntegration < ApplicationRecord
  # Polymorphic association - can belong to Profile or Student
  belongs_to :calendar_owner, polymorphic: true

  # Note: In production, consider encrypting these sensitive token fields
  # encrypts :google_access_token
  # encrypts :google_refresh_token

  # Validations
  validates :google_calendar_id, presence: true
  validates :google_access_token, presence: true
  validates :google_refresh_token, presence: true
  validates :token_expires_at, presence: true
  validates :calendar_owner_type, inclusion: { in: %w[Profile Student] }
  validates :calendar_owner_id, uniqueness: { scope: :calendar_owner_type }

  # Scopes
  scope :active, -> { where(is_active: true) }
  scope :expired, -> { where("token_expires_at < ?", Time.current) }
  scope :expiring_soon, -> { where("token_expires_at < ?", 1.hour.from_now) }
  scope :for_profiles, -> { where(calendar_owner_type: "Profile") }
  scope :for_students, -> { where(calendar_owner_type: "Student") }

  # Callbacks
  before_save :check_token_expiry

  # Instance methods
  def expired?
    token_expires_at < Time.current
  end

  def expiring_soon?
    token_expires_at < 1.hour.from_now
  end

  def needs_refresh?
    expired? || expiring_soon?
  end

  def deactivate!
    update!(is_active: false)
  end

  def activate!
    update!(is_active: true)
  end

  def refresh_tokens!(new_access_token, new_refresh_token = nil, expires_in = 3600)
    update!(
      google_access_token: new_access_token,
      google_refresh_token: new_refresh_token || google_refresh_token,
      token_expires_at: expires_in.seconds.from_now,
      is_active: true
    )
  end

  def owner_name
    case calendar_owner_type
    when "Profile"
      "#{calendar_owner.first_name} #{calendar_owner.last_name}"
    when "Student"
      "#{calendar_owner.first_name} #{calendar_owner.last_name}"
    else
      "Unknown"
    end
  end

  def owner_email
    calendar_owner.email
  end

  def profile?
    calendar_owner_type == "Profile"
  end

  def student?
    calendar_owner_type == "Student"
  end

  def teacher_profile?
    profile? && calendar_owner.teacher?
  end

  def parent_profile?
    profile? && calendar_owner.parent?
  end

  # Class methods
  def self.find_for_owner(owner)
    find_by(calendar_owner: owner)
  end

  def self.active_for_owner(owner)
    active.find_by(calendar_owner: owner)
  end

  def self.refresh_expiring_tokens!
    expiring_soon.active.find_each do |integration|
      GoogleTokenRefreshJob.perform_later(integration)
    end
  end

  private

  def check_token_expiry
    if expired? && is_active?
      self.is_active = false
      Rails.logger.warn "Deactivating expired Google Calendar integration for #{owner_name}"
    end
  end
end
