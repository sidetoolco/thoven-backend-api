class StudentSerializer
  include JSONAPI::Serializer
  attributes :id, :email, :first_name, :last_name, :profile_id, :created_at,
             :date_of_birth, :instruments_of_interest, :playing_level,
             :preferred_class_times, :learning_goals, :time_zone

  attribute :parent_profile do |student|
    if student.profile
      ProfileSerializer.new(student.profile).serializable_hash[:data][:attributes]
    end
  end

  attribute :profile_picture_url do |student|
    if student.profile_picture.attached?
      Rails.application.routes.url_helpers.rails_blob_url(student.profile_picture, only_path: false)
    end
  end
end
