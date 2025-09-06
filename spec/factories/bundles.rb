FactoryBot.define do
  factory :bundle do
    association :profile, :teacher
    name { Faker::Commerce.product_name }
    duration_value { rand(1..60) }
    duration_unit { Bundle::VALID_DURATION_UNITS.sample }
    price { Faker::Commerce.price(range: 10.0..500.0) }
    credits { rand(1..20) }
    description { Faker::Lorem.paragraph(sentence_count: 3) }
    instruments { Bundle::INSTRUMENT_KEYS.sample(rand(1..3)) }

    trait :minutes do
      duration_unit { "minutes" }
      duration_value { rand(15..120) }
    end

    trait :hours do
      duration_unit { "hours" }
      duration_value { rand(1..8) }
    end

    trait :days do
      duration_unit { "days" }
      duration_value { rand(1..7) }
    end

    trait :weeks do
      duration_unit { "weeks" }
      duration_value { rand(1..12) }
    end

    trait :months do
      duration_unit { "months" }
      duration_value { rand(1..6) }
    end

    trait :without_description do
      description { nil }
    end

    trait :expensive do
      price { Faker::Commerce.price(range: 500.0..2000.0) }
    end

    trait :cheap do
      price { Faker::Commerce.price(range: 5.0..50.0) }
    end

    trait :piano_lessons do
      instruments { [ "piano" ] }
      name { "Piano Lessons Bundle" }
    end

    trait :guitar_lessons do
      instruments { [ "guitar" ] }
      name { "Guitar Lessons Bundle" }
    end

    trait :vocal_coaching do
      instruments { [ "voice" ] }
      name { "Vocal Coaching Bundle" }
    end

    trait :multi_instrument do
      instruments { Bundle::INSTRUMENT_KEYS.sample(rand(2..4)) }
      name { "Multi-Instrument Bundle" }
    end

    trait :no_instruments do
      instruments { [] }
    end
  end
end
