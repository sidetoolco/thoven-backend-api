require 'rails_helper'

RSpec.describe Booking, type: :model do
  describe 'associations' do
    let(:booking) { build(:booking) }

    it 'belongs to student' do
      expect(booking.student).to be_present
      expect(booking.student).to be_a(Student)
    end

    it 'belongs to teacher_profile' do
      expect(booking.teacher_profile).to be_present
      expect(booking.teacher_profile).to be_a(Profile)
      expect(booking.teacher_profile.teacher?).to be true
    end

    it 'belongs to bundle_purchase' do
      expect(booking.bundle_purchase).to be_present
      expect(booking.bundle_purchase).to be_a(BundlePurchase)
    end

    it 'belongs to teacher_availability' do
      expect(booking.teacher_availability).to be_present
      expect(booking.teacher_availability).to be_a(TeacherAvailability)
    end

    it 'requires bundle_purchase' do
      booking.bundle_purchase = nil
      expect(booking).not_to be_valid
      expect(booking.errors[:bundle_purchase]).to include("must exist")
    end

    it 'requires teacher_availability' do
      booking.teacher_availability = nil
      expect(booking).not_to be_valid
      expect(booking.errors[:teacher_availability]).to include("must exist")
    end
  end

  describe 'validations' do
    subject { build(:booking) }

    it { should validate_presence_of(:scheduled_at) }
    it { should validate_presence_of(:duration_minutes) }
    it { should validate_presence_of(:status) }
    it { should validate_presence_of(:time_zone) }
    it { should validate_numericality_of(:duration_minutes).is_greater_than(0) }
  end

  describe 'enums' do
    it { should define_enum_for(:status).with_values(pending: 0, approved: 1, declined: 2, cancelled: 3, completed: 4) }
  end

  describe 'status transitions' do
    let(:booking) { create(:booking, :pending) }

    describe '#approve!' do
      it 'changes status from pending to approved' do
        expect { booking.approve! }.to change(booking, :status).from('pending').to('approved')
      end
    end

    describe '#decline!' do
      it 'changes status from pending to declined' do
        reason = 'Schedule conflict'
        notes = 'Sorry, not available'

        expect { booking.decline!(reason, notes) }
          .to change(booking, :status).from('pending').to('declined')

        expect(booking.decline_reason).to eq(reason)
        expect(booking.teacher_notes).to eq(notes)
      end
    end

    describe '#cancel!' do
      context 'when booking is pending' do
        it 'changes status to cancelled' do
          expect { booking.cancel! }.to change(booking, :status).from('pending').to('cancelled')
        end
      end

      context 'when booking is approved' do
        let(:approved_booking) { create(:booking, :approved) }

        it 'changes status to cancelled' do
          expect { approved_booking.cancel! }.to change(approved_booking, :status).from('approved').to('cancelled')
        end
      end
    end
  end

  describe 'status checking methods' do
    it 'correctly identifies when booking can be approved' do
      pending_booking = create(:booking, :pending)
      approved_booking = create(:booking, :approved)

      expect(pending_booking.can_be_approved?).to be true
      expect(approved_booking.can_be_approved?).to be false
    end

    it 'correctly identifies when booking can be declined' do
      pending_booking = create(:booking, :pending)
      approved_booking = create(:booking, :approved)

      expect(pending_booking.can_be_declined?).to be true
      expect(approved_booking.can_be_declined?).to be false
    end

    it 'correctly identifies when booking can be cancelled' do
      pending_booking = create(:booking, :pending)
      approved_booking = create(:booking, :approved)
      declined_booking = create(:booking, :declined)

      expect(pending_booking.can_be_cancelled?).to be true
      expect(approved_booking.can_be_cancelled?).to be true
      expect(declined_booking.can_be_cancelled?).to be false
    end
  end

  describe 'computed methods' do
    let(:booking) { create(:booking, duration_minutes: 90) }

    describe '#duration_display' do
      it 'displays duration correctly for minutes' do
        booking.update(duration_minutes: 45)
        expect(booking.duration_display).to eq('45 minutes')
      end

      it 'displays duration correctly for hours' do
        booking.update(duration_minutes: 120)
        expect(booking.duration_display).to eq('2 hours')
      end

      it 'displays duration correctly for mixed hours and minutes' do
        expect(booking.duration_display).to eq('1h 30m')
      end
    end

    describe '#scheduled_end_time' do
      it 'calculates end time correctly' do
        expected_end = booking.scheduled_at + 90.minutes
        expect(booking.scheduled_end_time).to eq(expected_end)
      end
    end

    describe '#student_name and #teacher_name' do
      it 'returns formatted names' do
        expect(booking.student_name).to eq("#{booking.student.first_name} #{booking.student.last_name}")
        expect(booking.teacher_name).to eq("#{booking.teacher_profile.first_name} #{booking.teacher_profile.last_name}")
      end
    end
  end

  describe 'validations' do
    describe 'scheduled_at_in_future' do
      it 'is invalid when scheduled in the past' do
        booking = build(:booking, scheduled_at: 1.hour.ago)
        expect(booking).not_to be_valid
        expect(booking.errors[:scheduled_at]).to include('must be in the future')
      end

      it 'is valid when scheduled in the future' do
        booking = build(:booking, scheduled_at: 1.hour.from_now)
        expect(booking).to be_valid
      end
    end

    describe 'teacher_profile_must_be_teacher' do
      it 'is invalid when teacher_profile is not a teacher' do
        parent_profile = create(:profile, :parent)
        student = create(:student)

        # Create required associations manually since factory won't create them for non-teacher
        teacher_profile = create(:profile, :teacher)
        bundle = create(:bundle, profile: teacher_profile)
        bundle_purchase = create(:bundle_purchase, profile: student.profile, bundle: bundle, status: :completed)
        create(:bundle_credit_balance, profile: student.profile, bundle_purchase: bundle_purchase, credits_purchased: 5, credits_remaining: 5)
        teacher_availability = create(:teacher_availability, teacher_profile: teacher_profile)

        booking = build(:booking,
                       student: student,
                       teacher_profile: parent_profile,  # This should cause the validation error
                       bundle_purchase: bundle_purchase,
                       teacher_availability: teacher_availability)

        expect(booking).not_to be_valid
        expect(booking.errors[:teacher_profile]).to include('must be a teacher profile')
      end
    end

    describe 'student_must_belong_to_parent_profile' do
      it 'is invalid when student does not belong to a parent profile' do
        teacher_profile = create(:profile, :teacher)
        student = build(:student, profile: teacher_profile)

        # This should fail due to the student model validation, but let's test it
        expect { student.save! }.to raise_error(ActiveRecord::RecordInvalid)
      end
    end
  end

  describe 'scopes' do
    let!(:pending_booking) do
      # Create unique availability to avoid conflicts
      teacher = create(:profile, :teacher)
      availability = create(:teacher_availability, teacher_profile: teacher, max_bookings: 5)
      create(:booking, :pending,
             teacher_profile: teacher,
             teacher_availability: availability,
             scheduled_at: availability.start_time,
             duration_minutes: 60)
    end

    let!(:approved_booking) do
      # Create unique availability to avoid conflicts
      teacher = create(:profile, :teacher)
      availability = create(:teacher_availability, teacher_profile: teacher, max_bookings: 5)
      create(:booking, :approved,
             teacher_profile: teacher,
             teacher_availability: availability,
             scheduled_at: availability.start_time,
             duration_minutes: 60)
    end

    let!(:declined_booking) do
      # Create unique availability to avoid conflicts
      teacher = create(:profile, :teacher)
      availability = create(:teacher_availability, teacher_profile: teacher, max_bookings: 5)
      create(:booking, :declined,
             teacher_profile: teacher,
             teacher_availability: availability,
             scheduled_at: availability.start_time,
             duration_minutes: 60)
    end

    let!(:upcoming_booking) do
      # Create unique availability to avoid conflicts
      teacher = create(:profile, :teacher)
      availability = create(:teacher_availability, teacher_profile: teacher, max_bookings: 5)
      create(:booking, :upcoming,
             teacher_profile: teacher,
             teacher_availability: availability,
             scheduled_at: availability.start_time,
             duration_minutes: 60)
    end

    let!(:past_booking) do
      # Create unique availability and booking, then move to past
      teacher = create(:profile, :teacher)
      availability = create(:teacher_availability, teacher_profile: teacher, max_bookings: 5)
      booking = create(:booking, :completed,
                      teacher_profile: teacher,
                      teacher_availability: availability,
                      scheduled_at: availability.start_time,
                      duration_minutes: 60)
      booking.update_column(:scheduled_at, 2.days.ago)
      booking
    end

    it 'filters pending_approval correctly' do
      expect(Booking.pending_approval).to include(pending_booking)
      expect(Booking.pending_approval).not_to include(approved_booking, declined_booking)
    end

    it 'filters active bookings correctly' do
      active_bookings = Booking.active
      expect(active_bookings).to include(pending_booking, approved_booking)
      expect(active_bookings).not_to include(declined_booking)
    end

    it 'filters upcoming bookings correctly' do
      expect(Booking.upcoming).to include(upcoming_booking)
      expect(Booking.upcoming).not_to include(past_booking)
    end

    it 'filters past bookings correctly' do
      expect(Booking.past).to include(past_booking)
      expect(Booking.past).not_to include(upcoming_booking)
    end
  end

  describe 'bundle-based booking system' do
    let(:parent_profile) { create(:profile, :parent) }
    let(:teacher_profile) { create(:profile, :teacher) }
    let(:student) { create(:student, profile: parent_profile) }
    let(:bundle) { create(:bundle, profile: teacher_profile, credits: 5) }
    let(:bundle_purchase) { create(:bundle_purchase, :completed, profile: parent_profile, bundle: bundle) }
    let!(:bundle_credit_balance) do
      create(:bundle_credit_balance,
        profile: parent_profile,
        bundle_purchase: bundle_purchase,
        credits_purchased: 5,
        credits_remaining: 3
      )
    end

    describe 'validations with bundle system' do
      context 'when bundle_purchase_required? is true' do
        let(:booking) do
          build(:booking,
            student: student,
            teacher_profile: teacher_profile,
            bundle_purchase: bundle_purchase,
            created_at: Time.parse("2025-08-29") # After migration date
          )
        end

        it 'validates bundle purchase belongs to parent' do
          other_parent = create(:profile, :parent)
          other_bundle_purchase = create(:bundle_purchase, :completed, profile: other_parent, bundle: bundle)
          booking.bundle_purchase = other_bundle_purchase

          expect(booking).not_to be_valid
          expect(booking.errors[:bundle_purchase]).to include("must belong to the student's parent")
        end

        it 'validates bundle purchase is for the same teacher' do
          other_teacher = create(:profile, :teacher)
          other_bundle = create(:bundle, profile: other_teacher)
          other_bundle_purchase = create(:bundle_purchase, :completed, profile: parent_profile, bundle: other_bundle)
          booking.bundle_purchase = other_bundle_purchase

          expect(booking).not_to be_valid
          expect(booking.errors[:bundle_purchase]).to include("must be for the selected teacher")
        end

        it 'validates sufficient credits are available' do
          bundle_credit_balance.update!(credits_remaining: 0)

          expect(booking).not_to be_valid
          expect(booking.errors[:base]).to include("Insufficient credits available in the selected bundle")
        end

        it 'is valid when all conditions are met' do
          expect(booking).to be_valid
        end
      end

      context 'when bundle_purchase_required? is false (legacy booking)' do
        let(:booking) do
          build(:booking,
            student: student,
            teacher_profile: teacher_profile,
            bundle_purchase: nil,
            created_at: Time.parse("2025-08-27") # Before migration date
          )
        end

        it 'does not require bundle purchase validations' do
          expect(booking).to be_valid
        end
      end
    end

    describe 'credit management' do
      let(:booking) do
        create(:booking,
          student: student,
          teacher_profile: teacher_profile,
          bundle_purchase: bundle_purchase,
          status: :pending,
          created_at: Time.parse("2025-08-29")
        )
      end

      describe '#approve!' do
        it 'deducts credits when approved' do
          expect {
            booking.approve!
          }.to change { bundle_credit_balance.reload.credits_remaining }.from(3).to(2)
        end

        it 'creates a credit transaction' do
          expect {
            booking.approve!
          }.to change { CreditTransaction.count }.by(1)

          transaction = CreditTransaction.last
          expect(transaction.profile).to eq(parent_profile)
          expect(transaction.bundle_credit_balance).to eq(bundle_credit_balance)
          expect(transaction.booking).to eq(booking)
          expect(transaction.amount).to eq(-1)
          expect(transaction.transaction_type).to eq('debit')
        end

        it 'does not deduct credits twice if already deducted' do
          booking.approve!
          initial_credits = bundle_credit_balance.reload.credits_remaining

          # Simulate another approval attempt
          booking.update_column(:status, :pending)
          booking.approve!

          expect(bundle_credit_balance.reload.credits_remaining).to eq(initial_credits)
        end
      end

      describe '#cancel!' do
        context 'when booking was previously approved' do
          before do
            booking.approve!
          end

          it 'restores credits when cancelled' do
            expect {
              booking.cancel!
            }.to change { bundle_credit_balance.reload.credits_remaining }.from(2).to(3)
          end

          it 'creates a credit restoration transaction' do
            expect {
              booking.cancel!
            }.to change { CreditTransaction.count }.by(1)

            # Get the credit restoration transaction specifically
            credit_transaction = CreditTransaction.where(
              booking: booking,
              transaction_type: :credit
            ).last

            expect(credit_transaction.amount).to eq(1)
            expect(credit_transaction.transaction_type).to eq('credit')
            expect(credit_transaction.description).to include('Credit restored')
          end
        end

        context 'when booking was never approved' do
          it 'does not restore credits' do
            expect {
              booking.cancel!
            }.not_to change { bundle_credit_balance.reload.credits_remaining }
          end
        end
      end

      describe '#decline!' do
        context 'when booking was previously approved then declined' do
          before do
            booking.approve!
            booking.update_column(:status, :pending) # Reset for decline
          end

          it 'restores credits when declined' do
            expect {
              booking.decline!('Not available')
            }.to change { bundle_credit_balance.reload.credits_remaining }.from(2).to(3)
          end
        end
      end
    end

    describe 'bundle information methods' do
      let(:booking) do
        create(:booking,
          student: student,
          teacher_profile: teacher_profile,
          bundle_purchase: bundle_purchase
        )
      end

      describe '#bundle' do
        it 'returns the associated bundle' do
          expect(booking.bundle).to eq(bundle)
        end
      end

      describe '#bundle_credit_balance' do
        it 'returns the associated bundle credit balance' do
          expect(booking.bundle_credit_balance).to eq(bundle_credit_balance)
        end
      end

      describe '#parent_profile' do
        it 'returns the parent profile through student' do
          expect(booking.parent_profile).to eq(parent_profile)
        end
      end

      describe '#credits_deducted?' do
        it 'returns false when no credits have been deducted' do
          expect(booking.credits_deducted?).to be false
        end

        it 'returns true when credits have been deducted' do
          booking.approve!
          expect(booking.credits_deducted?).to be true
        end
      end
    end
  end
end
