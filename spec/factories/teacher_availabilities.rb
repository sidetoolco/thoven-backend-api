FactoryBot.define do
  factory :teacher_availability do
    association :teacher_profile, factory: [ :profile, :teacher ]
    start_time { 2.hours.from_now }
    end_time { 3.hours.from_now }
    max_bookings { 1 }
    status { :active }
    is_recurring { false }
    recurrence_pattern { {} }
    notes { "Available for lessons" }

    trait :with_multiple_slots do
      max_bookings { 3 }
    end

    trait :recurring_weekly do
      is_recurring { true }
      recurrence_pattern do
        {
          "frequency" => "weekly",
          "interval" => 1,
          "days" => [ "Monday", "Wednesday", "Friday" ]
        }
      end
    end

    trait :paused do
      status { :paused }
    end

    trait :booked do
      status { :booked }
    end

    trait :cancelled do
      status { :cancelled }
    end

    trait :past do
      start_time { 2.hours.ago }
      end_time { 1.hour.ago }

      # Skip the validation for test purposes
      after(:build) do |availability|
        availability.define_singleton_method(:start_time_in_future) { true }
      end
    end

    trait :long_session do
      start_time { 2.hours.from_now }
      end_time { 4.hours.from_now } # 2 hour session
    end
  end
end
