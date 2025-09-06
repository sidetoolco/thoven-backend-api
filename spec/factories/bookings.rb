FactoryBot.define do
  factory :booking do
    association :student
    association :teacher_profile, factory: [ :profile, :teacher ]

    scheduled_at { 2.days.from_now.beginning_of_hour }
    duration_minutes { 60 }
    status { :pending }
    time_zone { 'America/New_York' }
    notes { 'Looking forward to the lesson!' }

    # Handle bundle_purchase and teacher_availability creation automatically but allow override
    after(:build) do |booking, evaluator|
      if booking.bundle_purchase.nil? && booking.teacher_profile&.teacher?
        # Create a valid bundle purchase for this teacher
        parent_profile = booking.student.profile
        bundle = create(:bundle, profile: booking.teacher_profile)
        bundle_purchase = create(:bundle_purchase,
                                profile: parent_profile,
                                bundle: bundle,
                                status: :completed)
        create(:bundle_credit_balance,
               profile: parent_profile,
               bundle_purchase: bundle_purchase,
               credits_purchased: 5,
               credits_remaining: 5)
        booking.bundle_purchase = bundle_purchase
      end

      if booking.teacher_availability.nil? && booking.teacher_profile&.teacher?
        # Create a valid teacher availability for this teacher that encompasses the booking time
        booking_start = booking.scheduled_at || 2.days.from_now
        booking_duration = booking.duration_minutes || 60

        if booking_start < Time.current
          # For past bookings, create a past availability and save without validation
          past_start = booking_start - 30.minutes
          past_end = booking_start + booking_duration.minutes

          teacher_availability = build(:teacher_availability, :past,
                                      teacher_profile: booking.teacher_profile,
                                      start_time: past_start,
                                      end_time: past_end,
                                      max_bookings: 3)
          teacher_availability.save!(validate: false)
          booking.teacher_availability = teacher_availability
        else
          # For future bookings, create normally
          teacher_availability = create(:teacher_availability,
                                      teacher_profile: booking.teacher_profile,
                                      start_time: booking_start,
                                      end_time: booking_start + booking_duration.minutes,
                                      max_bookings: 3) # Allow multiple bookings for tests
          booking.teacher_availability = teacher_availability
        end
      end
    end

    trait :approved do
      status { :approved }
      teacher_notes { 'Approved! See you soon.' }
    end

    trait :declined do
      status { :declined }
      decline_reason { 'Schedule conflict' }
      teacher_notes { 'Sorry, I have a conflict at that time.' }
    end

    trait :cancelled do
      status { :cancelled }
    end

    trait :completed do
      status { :completed }
      scheduled_at { 2.days.ago }
    end

    trait :with_credits_cost do
      # In the future, this could vary by teacher/lesson type
      # For now, all bookings cost 1 credit
    end

    trait :with_custom_price do
      price_cents { 5000 } # $50.00
    end

    trait :upcoming do
      scheduled_at { 2.days.from_now.beginning_of_hour }
    end

    trait :past do
      scheduled_at { 2.days.ago }
      status { :completed }  # Past bookings should be completed
    end

    trait :with_calendar_event do
      status { :approved }
      google_calendar_event_id { "calendar_event_#{SecureRandom.hex(8)}" }
    end



    trait :with_teacher_availability do
      association :teacher_availability

      after(:build) do |booking|
        if booking.teacher_availability.present? && booking.teacher_profile.present?
          booking.teacher_availability.teacher_profile = booking.teacher_profile
        end
      end
    end
  end
end
