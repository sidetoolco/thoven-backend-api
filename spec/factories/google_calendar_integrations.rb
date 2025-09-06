FactoryBot.define do
  factory :google_calendar_integration do
    google_calendar_id { "primary" }
    google_access_token { "mock_access_token_#{SecureRandom.hex(16)}" }
    google_refresh_token { "mock_refresh_token_#{SecureRandom.hex(16)}" }
    token_expires_at { 1.hour.from_now }
    is_active { true }

    # Polymorphic association - can be Profile or Student
    trait :for_profile do
      association :calendar_owner, factory: :profile
    end

    trait :for_student do
      association :calendar_owner, factory: :student
    end

    trait :for_teacher_profile do
      association :calendar_owner, factory: [ :profile, :teacher ]
    end

    trait :for_parent_profile do
      association :calendar_owner, factory: [ :profile, :parent ]
    end

    trait :expired do
      token_expires_at { 1.hour.ago }
      is_active { false }
    end

    trait :expiring_soon do
      token_expires_at { 30.minutes.from_now }
    end

    trait :inactive do
      is_active { false }
    end

    trait :active do
      is_active { true }
      token_expires_at { 1.hour.from_now }
    end
  end
end
