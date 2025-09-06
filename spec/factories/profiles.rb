FactoryBot.define do
  factory :profile do
    association :user
    profile_type { Profile::PARENT }
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    email { Faker::Internet.email }
    phone_number { "+1#{Faker::Number.number(digits: 10)}" }
    street_address { Faker::Address.street_address }
    city { Faker::Address.city }
    state { Faker::Address.state_abbr }
    zip_code { Faker::Address.zip_code }
    intro_paragraph { Faker::Lorem.sentence(word_count: 15) }

    trait :admin do
      profile_type { Profile::ADMIN }
    end

    trait :parent do
      profile_type { Profile::PARENT }
    end

    trait :teacher do
      profile_type { Profile::TEACHER }
      online_lessons { true }
      instruments_taught { [ "Piano", "Guitar" ] }
      age_groups_taught { [ "4-7", "8-11" ] }
      teaching_availability {
        [
          { "day" => "Monday", "start_time" => "15:00", "end_time" => "18:00" },
          { "day" => "Wednesday", "start_time" => "10:00", "end_time" => "12:00" }
        ]
      }
      introduction { "Experienced teacher introduction." }
      teaching_method { "My teaching philosophy is student-centered and creative." }
    end

    trait :without_phone do
      phone_number { nil }
    end
  end
end
