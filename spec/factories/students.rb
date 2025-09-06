FactoryBot.define do
  factory :student do
    email { Faker::Internet.email }
    password { 'password123' }
    password_confirmation { 'password123' }
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    date_of_birth { Faker::Date.birthday(min_age: 5, max_age: 18) }
    instruments_of_interest { [ 'Piano', 'Guitar' ].sample(rand(1..2)) }
    playing_level { [ :unsure, :beginner, :intermediate, :advanced ].sample }
    learning_goals { Faker::Lorem.paragraph(sentence_count: 2) }
    time_zone { 'Eastern Time (US & Canada)' }
    preferred_class_times do
      [
        {
          'day' => [ 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday' ].sample,
          'start_time' => '15:00',
          'end_time' => '16:00'
        }
      ]
    end

    # Create a parent profile and associate student with it
    profile { association(:profile, :parent) }

    trait :with_profile_picture do
      after(:build) do |student|
        student.profile_picture.attach(
          io: File.open(Rails.root.join('spec', 'fixtures', 'files', 'test_image.jpg')),
          filename: 'test_image.jpg',
          content_type: 'image/jpeg'
        )
      end
    end

    trait :advanced_student do
      playing_level { :advanced }
      instruments_of_interest { [ 'Piano', 'Violin/Viola', 'Cello' ] }
      learning_goals { 'Preparing for conservatory auditions and advanced repertoire study.' }
    end

    trait :beginner_student do
      playing_level { :beginner }
      instruments_of_interest { [ 'Piano' ] }
      learning_goals { 'Learn basic music theory and simple songs.' }
    end
  end
end
