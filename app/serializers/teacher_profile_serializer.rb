class TeacherProfileSerializer
  include JSONAPI::Serializer
  attributes :id, :first_name, :last_name, :email, :phone_number, :created_at,
             :city, :state, :intro_paragraph, :online_lessons, :instruments_taught,
             :age_groups_taught, :teaching_availability, :introduction, :teaching_method

  attribute :full_name do |profile|
    "#{profile.first_name} #{profile.last_name}"
  end

  attribute :location do |profile|
    "#{profile.city}, #{profile.state}"
  end

  attribute :profile_picture_url do |profile|
    Rails.application.routes.url_helpers.rails_blob_url(profile.profile_picture, only_path: true) if profile.profile_picture.attached?
  end

  attribute :video_introduction_url do |profile|
    Rails.application.routes.url_helpers.rails_blob_url(profile.video_introduction, only_path: true) if profile.video_introduction.attached?
  end

  attribute :instruments_count do |profile|
    profile.instruments_taught&.length || 0
  end

  attribute :age_groups_count do |profile|
    profile.age_groups_taught&.length || 0
  end

  attribute :availability_slots_count do |profile|
    profile.teaching_availability&.length || 0
  end

  # Bundle information
  attribute :bundles_count do |profile|
    profile.bundles.count
  end

  attribute :has_bundles do |profile|
    profile.bundles.any?
  end

  # Include bundles relationship
  has_many :bundles, serializer: BundleSerializer
end
