class ProfileSerializer
  include JSONAPI::Serializer
  attributes :id, :profile_type, :first_name, :last_name, :email, :phone_number, :created_at,
             :street_address, :city, :state, :zip_code, :intro_paragraph,
             :online_lessons, :instruments_taught, :age_groups_taught, :teaching_availability,
             :introduction, :teaching_method

  attribute :profile_type_name do |profile|
    profile.profile_type_name
  end

  attribute :profile_picture_url do |profile|
    Rails.application.routes.url_helpers.rails_blob_url(profile.profile_picture, only_path: true) if profile.profile_picture.attached?
  end

  attribute :video_introduction_url do |profile|
    Rails.application.routes.url_helpers.rails_blob_url(profile.video_introduction, only_path: true) if profile.video_introduction.attached?
  end

  # Teacher-specific attributes
  attribute :bundles_count, if: proc { |profile| profile.teacher? } do |profile|
    profile.bundles.count
  end

  attribute :bundles_sold_count, if: proc { |profile| profile.teacher? } do |profile|
    profile.bundle_sales.completed.count
  end

  attribute :total_revenue, if: proc { |profile| profile.teacher? } do |profile|
    profile.bundle_sales.completed.joins(:bundle).sum("bundles.price")
  end
end
