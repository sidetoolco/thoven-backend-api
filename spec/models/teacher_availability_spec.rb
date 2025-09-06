require 'rails_helper'

RSpec.describe TeacherAvailability, type: :model do
  # Associations
  it { should belong_to(:teacher_profile).class_name('Profile') }
  it { should have_many(:bookings).dependent(:restrict_with_exception) }

  # Validations
  it { should validate_presence_of(:start_time) }
  it { should validate_presence_of(:end_time) }
  it { should validate_presence_of(:max_bookings) }
  it { should validate_numericality_of(:max_bookings).is_greater_than(0) }
  it { should validate_presence_of(:status) }

  # Enums
  it { should define_enum_for(:status).with_values(active: 0, paused: 1, booked: 2, cancelled: 3) }

  describe 'custom validations' do
    let(:teacher_profile) { create(:profile, :teacher) }
    let(:parent_profile) { create(:profile, :parent) }

    describe '#teacher_profile_must_be_teacher' do
      it 'is valid with a teacher profile' do
        availability = build(:teacher_availability, teacher_profile: teacher_profile)
        expect(availability).to be_valid
      end

      it 'is invalid with a non-teacher profile' do
        availability = build(:teacher_availability, teacher_profile: parent_profile)
        expect(availability).to_not be_valid
        expect(availability.errors[:teacher_profile]).to include('must be a teacher profile')
      end
    end

    describe '#end_time_after_start_time' do
      it 'is valid when end_time is after start_time' do
        availability = build(:teacher_availability,
                            teacher_profile: teacher_profile,
                            start_time: 1.hour.from_now,
                            end_time: 2.hours.from_now)
        expect(availability).to be_valid
      end

      it 'is invalid when end_time is before start_time' do
        availability = build(:teacher_availability,
                            teacher_profile: teacher_profile,
                            start_time: 2.hours.from_now,
                            end_time: 1.hour.from_now)
        expect(availability).to_not be_valid
        expect(availability.errors[:end_time]).to include('must be after start time')
      end

      it 'is invalid when end_time equals start_time' do
        time = 1.hour.from_now
        availability = build(:teacher_availability,
                            teacher_profile: teacher_profile,
                            start_time: time,
                            end_time: time)
        expect(availability).to_not be_valid
        expect(availability.errors[:end_time]).to include('must be after start time')
      end
    end

    describe '#start_time_in_future' do
      it 'is valid when start_time is in the future' do
        availability = build(:teacher_availability,
                            teacher_profile: teacher_profile,
                            start_time: 1.hour.from_now,
                            end_time: 2.hours.from_now)
        expect(availability).to be_valid
      end

      it 'is invalid when start_time is in the past' do
        availability = build(:teacher_availability,
                            teacher_profile: teacher_profile,
                            start_time: 1.hour.ago,
                            end_time: 30.minutes.ago)
        expect(availability).to_not be_valid
        expect(availability.errors[:start_time]).to include('must be in the future')
      end
    end

    describe '#no_overlapping_availability' do
      let!(:existing_availability) do
        create(:teacher_availability,
               teacher_profile: teacher_profile,
               start_time: 2.hours.from_now,
               end_time: 3.hours.from_now,
               status: :active)
      end

      it 'is valid when there is no overlap' do
        availability = build(:teacher_availability,
                            teacher_profile: teacher_profile,
                            start_time: 4.hours.from_now,
                            end_time: 5.hours.from_now)
        expect(availability).to be_valid
      end

      it 'is invalid when there is overlap' do
        availability = build(:teacher_availability,
                            teacher_profile: teacher_profile,
                            start_time: 2.5.hours.from_now,
                            end_time: 3.5.hours.from_now)
        expect(availability).to_not be_valid
        expect(availability.errors[:base]).to include('This time slot overlaps with existing availability')
      end

      it 'allows overlap for non-active availabilities' do
        existing_availability.update!(status: :cancelled)
        availability = build(:teacher_availability,
                            teacher_profile: teacher_profile,
                            start_time: 2.5.hours.from_now,
                            end_time: 3.5.hours.from_now)
        expect(availability).to be_valid
      end
    end
  end

  describe 'instance methods' do
    let(:teacher_profile) { create(:profile, :teacher) }
    let(:availability) do
      create(:teacher_availability,
             teacher_profile: teacher_profile,
             start_time: 1.hour.from_now,
             end_time: 2.hours.from_now,
             max_bookings: 2)
    end

    # Helper method to create valid bookings for the availability
    def create_booking_for_availability(availability, status: :approved)
      parent_profile = create(:profile, :parent)
      student = create(:student, profile: parent_profile)
      bundle = create(:bundle, profile: availability.teacher_profile)
      bundle_purchase = create(:bundle_purchase, profile: parent_profile, bundle: bundle, status: :completed)
      create(:bundle_credit_balance, profile: parent_profile, bundle_purchase: bundle_purchase, credits_purchased: 5, credits_remaining: 5)

      create(:booking,
             student: student,
             teacher_availability: availability,
             teacher_profile: availability.teacher_profile,
             bundle_purchase: bundle_purchase,
             scheduled_at: availability.start_time,
             duration_minutes: availability.duration_minutes,
             status: status)
    end

    describe '#duration_minutes' do
      it 'returns the duration in minutes' do
        expect(availability.duration_minutes).to eq(60)
      end
    end

    describe '#teacher_name' do
      it 'returns the teacher full name' do
        expected_name = "#{teacher_profile.first_name} #{teacher_profile.last_name}"
        expect(availability.teacher_name).to eq(expected_name)
      end
    end

    describe '#available_for_booking?' do
      it 'returns true when active, has slots, and is in the future' do
        expect(availability.available_for_booking?).to be true
      end

      it 'returns false when not active' do
        availability.update!(status: :paused)
        expect(availability.available_for_booking?).to be false
      end

      it 'returns false when fully booked' do
        2.times { create_booking_for_availability(availability, status: :approved) }
        expect(availability.available_for_booking?).to be false
      end

      it 'returns false when in the past' do
        availability.update!(start_time: 2.hours.ago, end_time: 1.hour.ago)
        expect(availability.available_for_booking?).to be false
      end
    end

    describe '#current_bookings_count' do
      it 'returns the count of active bookings' do
        # Increase max_bookings to allow for multiple test bookings
        availability.update!(max_bookings: 5)

        create_booking_for_availability(availability, status: :approved)
        create_booking_for_availability(availability, status: :pending)
        create_booking_for_availability(availability, status: :cancelled)

        expect(availability.current_bookings_count).to eq(2)
      end
    end

    describe '#remaining_slots' do
      it 'returns the number of remaining booking slots' do
        create_booking_for_availability(availability, status: :approved)
        expect(availability.remaining_slots).to eq(1)
      end
    end

    describe '#fully_booked?' do
      it 'returns true when all slots are taken' do
        2.times { create_booking_for_availability(availability, status: :approved) }
        expect(availability.fully_booked?).to be true
      end

      it 'returns false when slots are available' do
        create_booking_for_availability(availability, status: :approved)
        expect(availability.fully_booked?).to be false
      end
    end

    describe '#mark_as_booked_if_full!' do
      it 'marks as booked when fully booked and active' do
        2.times { create_booking_for_availability(availability, status: :approved) }

        expect { availability.mark_as_booked_if_full! }
          .to change { availability.reload.status }.from('active').to('booked')
      end

      it 'does not change status when not fully booked' do
        create_booking_for_availability(availability, status: :approved)

        expect { availability.mark_as_booked_if_full! }
          .not_to change { availability.reload.status }
      end
    end

    describe '#mark_as_active_if_available!' do
      it 'marks as active when slots become available' do
        availability.update!(status: :booked)

        expect { availability.mark_as_active_if_available! }
          .to change { availability.reload.status }.from('booked').to('active')
      end

      it 'does not change status when still fully booked' do
        2.times { create_booking_for_availability(availability, status: :approved) }
        availability.update!(status: :booked)

        expect { availability.mark_as_active_if_available! }
          .not_to change { availability.reload.status }
      end
    end
  end

  describe 'scopes' do
    let(:teacher_profile) { create(:profile, :teacher) }
    let!(:active_availability) { create(:teacher_availability, teacher_profile: teacher_profile, status: :active, start_time: 2.hours.from_now, end_time: 3.hours.from_now) }
    let!(:paused_availability) { create(:teacher_availability, teacher_profile: teacher_profile, status: :paused, start_time: 4.hours.from_now, end_time: 5.hours.from_now) }
    let!(:upcoming_availability) { create(:teacher_availability, teacher_profile: teacher_profile, start_time: 6.hours.from_now, end_time: 7.hours.from_now) }
    let!(:past_availability) do
      availability = build(:teacher_availability, teacher_profile: teacher_profile, start_time: 3.hours.ago, end_time: 2.hours.ago)
      availability.save!(validate: false)
      availability
    end

    describe '.available_for_booking' do
      it 'returns only active availabilities' do
        expect(TeacherAvailability.available_for_booking).to include(active_availability)
        expect(TeacherAvailability.available_for_booking).not_to include(paused_availability)
      end
    end

    describe '.upcoming' do
      it 'returns only future availabilities' do
        expect(TeacherAvailability.upcoming).to include(upcoming_availability)
        expect(TeacherAvailability.upcoming).not_to include(past_availability)
      end
    end

    describe '.past' do
      it 'returns only past availabilities' do
        expect(TeacherAvailability.past).to include(past_availability)
        expect(TeacherAvailability.past).not_to include(upcoming_availability)
      end
    end

    describe '.for_teacher' do
      let(:other_teacher) { create(:profile, :teacher) }
      let!(:other_availability) { create(:teacher_availability, teacher_profile: other_teacher, start_time: 8.hours.from_now, end_time: 9.hours.from_now) }

      it 'returns availabilities for specified teacher only' do
        results = TeacherAvailability.for_teacher(teacher_profile)
        expect(results).to include(active_availability)
        expect(results).not_to include(other_availability)
      end
    end
  end
end
