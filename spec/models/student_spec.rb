require 'rails_helper'

RSpec.describe Student, type: :model do
  describe 'associations' do
    it { should belong_to(:profile) }
  end

  describe 'validations' do
    subject { build(:student) }

    it { should validate_presence_of(:email) }
    it { should validate_uniqueness_of(:email).case_insensitive }
    it { should validate_presence_of(:password) }
    it { should validate_length_of(:password).is_at_least(6) }
    it { should validate_presence_of(:first_name) }
    it { should validate_presence_of(:last_name) }
    it { should validate_presence_of(:profile_id) }
  end

  describe 'new field validations' do
    let(:parent_profile) { create(:profile, :parent) }
    let(:student) { build(:student, profile: parent_profile) }

    describe 'playing_level' do
      it 'allows valid playing levels' do
        %w[unsure beginner intermediate advanced].each do |level|
          student.playing_level = level
          expect(student).to be_valid
        end
      end

      it 'requires playing_level' do
        student.playing_level = nil
        expect(student).not_to be_valid
        expect(student.errors[:playing_level]).to include("can't be blank")
      end

      it 'rejects invalid playing levels' do
        expect {
          student.playing_level = 'expert'
        }.to raise_error(ArgumentError, /is not a valid playing_level/)
      end
    end

    describe 'time_zone' do
      it 'allows valid time zones' do
        student.time_zone = 'Eastern Time (US & Canada)'
        expect(student).to be_valid
      end

      it 'requires time_zone' do
        student.time_zone = ''
        expect(student).not_to be_valid
        expect(student.errors[:time_zone]).to include("can't be blank")
      end

      it 'requires time_zone to be present' do
        student.time_zone = nil
        expect(student).not_to be_valid
        expect(student.errors[:time_zone]).to include("can't be blank")
      end

      it 'rejects invalid time zones' do
        student.time_zone = 'Invalid/TimeZone'
        expect(student).not_to be_valid
        expect(student.errors[:time_zone]).to include('is not a valid time zone')
      end
    end

    describe 'date_of_birth' do
      it 'allows valid past dates' do
        student.date_of_birth = 10.years.ago.to_date
        expect(student).to be_valid
      end

      it 'requires date_of_birth' do
        student.date_of_birth = nil
        expect(student).not_to be_valid
        expect(student.errors[:date_of_birth]).to include("can't be blank")
      end

      it 'rejects future dates' do
        student.date_of_birth = 1.day.from_now.to_date
        expect(student).not_to be_valid
        expect(student.errors[:date_of_birth]).to be_present
      end

      it 'rejects today\'s date' do
        student.date_of_birth = Date.current
        expect(student).not_to be_valid
        expect(student.errors[:date_of_birth]).to be_present
      end
    end

    describe 'instruments_of_interest' do
      it 'allows valid instruments' do
        student.instruments_of_interest = [ 'Piano', 'Guitar', 'Violin/Viola' ]
        expect(student).to be_valid
      end

      it 'allows all valid instruments' do
        student.instruments_of_interest = Student::VALID_INSTRUMENTS
        expect(student).to be_valid
      end

      it 'requires at least one instrument' do
        student.instruments_of_interest = []
        expect(student).not_to be_valid
        expect(student.errors[:instruments_of_interest]).to include("can't be blank")
      end

      it 'requires instruments_of_interest to be present' do
        student.instruments_of_interest = nil
        expect(student).not_to be_valid
        expect(student.errors[:instruments_of_interest]).to include("can't be blank")
      end

      it 'rejects invalid instruments' do
        student.instruments_of_interest = [ 'Piano', 'InvalidInstrument' ]
        expect(student).not_to be_valid
        expect(student.errors[:instruments_of_interest]).to include('contains invalid instruments: InvalidInstrument. Valid instruments are: Piano, Guitar, Violin/Viola, Cello, Drums, Trumpet, Flute, Clarinet, Voice, Saxophone, Trombone')
      end

      it 'rejects multiple invalid instruments' do
        student.instruments_of_interest = [ 'Piano', 'InvalidInstrument1', 'Guitar', 'InvalidInstrument2' ]
        expect(student).not_to be_valid
        expect(student.errors[:instruments_of_interest]).to include('contains invalid instruments: InvalidInstrument1, InvalidInstrument2. Valid instruments are: Piano, Guitar, Violin/Viola, Cello, Drums, Trumpet, Flute, Clarinet, Voice, Saxophone, Trombone')
      end

      it 'accepts single valid instrument' do
        student.instruments_of_interest = [ 'Piano' ]
        expect(student).to be_valid
      end

      it 'accepts multiple valid instruments' do
        student.instruments_of_interest = [ 'Piano', 'Guitar', 'Drums', 'Voice' ]
        expect(student).to be_valid
      end

      it 'rejects instruments with wrong case' do
        student.instruments_of_interest = [ 'piano', 'GUITAR' ]
        expect(student).not_to be_valid
        expect(student.errors[:instruments_of_interest]).to include('contains invalid instruments: piano, GUITAR. Valid instruments are: Piano, Guitar, Violin/Viola, Cello, Drums, Trumpet, Flute, Clarinet, Voice, Saxophone, Trombone')
      end

      it 'rejects instruments with extra spaces' do
        student.instruments_of_interest = [ ' Piano ', 'Guitar ' ]
        expect(student).not_to be_valid
        expect(student.errors[:instruments_of_interest]).to include('contains invalid instruments:  Piano , Guitar . Valid instruments are: Piano, Guitar, Violin/Viola, Cello, Drums, Trumpet, Flute, Clarinet, Voice, Saxophone, Trombone')
      end

      it 'converts string assignment to empty array (Rails behavior)' do
        student.instruments_of_interest = 'Piano'
        expect(student.instruments_of_interest).to eq([])
      end

      it 'converts integer assignment to string and rejects as invalid instrument (Rails behavior)' do
        student.instruments_of_interest = 123
        expect(student.instruments_of_interest).to eq("123")
        expect(student).not_to be_valid
        expect(student.errors[:instruments_of_interest]).to include('must be an array')
      end
    end

    describe 'preferred_class_times' do
      it 'allows valid time slot format' do
        student.preferred_class_times = [
          { 'day' => 'Monday', 'start_time' => '14:00', 'end_time' => '15:00' },
          { 'day' => 'Wednesday', 'start_time' => '16:30', 'end_time' => '17:30' }
        ]
        expect(student).to be_valid
      end

      it 'requires at least one time slot' do
        student.preferred_class_times = []
        expect(student).not_to be_valid
        expect(student.errors[:preferred_class_times]).to include("can't be blank")
      end

      it 'requires preferred_class_times to be present' do
        student.preferred_class_times = nil
        expect(student).not_to be_valid
        expect(student.errors[:preferred_class_times]).to include("can't be blank")
      end

      it 'rejects non-array values' do
        student.preferred_class_times = 'Monday 2pm'
        expect(student).not_to be_valid
        expect(student.errors[:preferred_class_times]).to include('must be an array')
      end

      it 'rejects array with non-hash elements' do
        student.preferred_class_times = [ 'Monday', { 'day' => 'Tuesday' } ]
        expect(student).not_to be_valid
        expect(student.errors[:preferred_class_times]).to include('entry 1 must be a hash')
      end

      it 'rejects hash missing required keys' do
        student.preferred_class_times = [ { 'day' => 'Monday' } ]
        expect(student).not_to be_valid
        expect(student.errors[:preferred_class_times]).to include('entry 1 missing keys: start_time, end_time')
      end

      it 'rejects invalid day names' do
        student.preferred_class_times = [
          { 'day' => 'Moonday', 'start_time' => '14:00', 'end_time' => '15:00' }
        ]
        expect(student).not_to be_valid
        expect(student.errors[:preferred_class_times]).to be_present
      end

      it 'rejects invalid time format' do
        student.preferred_class_times = [
          { 'day' => 'Monday', 'start_time' => '2pm', 'end_time' => '15:00' }
        ]
        expect(student).not_to be_valid
        expect(student.errors[:preferred_class_times]).to be_present
      end
    end

    describe 'learning_goals' do
      it 'allows nil learning_goals (optional field)' do
        student.learning_goals = nil
        expect(student).to be_valid
      end

      it 'allows blank learning_goals (optional field)' do
        student.learning_goals = ''
        expect(student).to be_valid
      end

      it 'allows learning_goals with content' do
        student.learning_goals = 'Learn piano and music theory'
        expect(student).to be_valid
      end
    end
  end

  describe 'enums' do
    it 'defines playing_level enum' do
      expect(Student.playing_levels).to eq({
        'unsure' => 0,
        'beginner' => 1,
        'intermediate' => 2,
        'advanced' => 3
      })
    end

    it 'provides enum helper methods' do
      student = create(:student, playing_level: :beginner)
      expect(student.beginner?).to be true
      expect(student.intermediate?).to be false
    end
  end

  describe 'constants' do
    describe 'VALID_INSTRUMENTS' do
      it 'contains all expected instruments' do
        expected_instruments = [
          'Piano',
          'Guitar',
          'Violin/Viola',
          'Cello',
          'Drums',
          'Trumpet',
          'Flute',
          'Clarinet',
          'Voice',
          'Saxophone',
          'Trombone'
        ]
        expect(Student::VALID_INSTRUMENTS).to eq(expected_instruments)
      end

      it 'is frozen to prevent modification' do
        expect(Student::VALID_INSTRUMENTS).to be_frozen
      end
    end
  end

  describe 'Active Storage' do
    it 'has one attached profile_picture' do
      student = build(:student)
      expect(student.profile_picture).to be_an_instance_of(ActiveStorage::Attached::One)
    end

    it 'can attach a profile picture' do
      student = create(:student, :with_profile_picture)
      expect(student.profile_picture).to be_attached
    end
  end

  describe 'devise modules' do
    it 'includes database_authenticatable' do
      expect(Student.devise_modules).to include(:database_authenticatable)
    end

    it 'includes registerable' do
      expect(Student.devise_modules).to include(:registerable)
    end

    it 'includes jwt_authenticatable' do
      expect(Student.devise_modules).to include(:jwt_authenticatable)
    end
  end

  describe 'jti field' do
    let(:student) { create(:student) }

    it 'has a jti field' do
      expect(student.jti).to be_present
    end

    it 'has a unique jti' do
      student2 = create(:student)
      expect(student.jti).not_to eq(student2.jti)
    end
  end

  describe 'profile association validation' do
    context 'when profile is a parent' do
      it 'is valid' do
        parent_profile = create(:profile, :parent)
        student = build(:student, profile: parent_profile)
        expect(student).to be_valid
      end
    end

    context 'when profile is not a parent' do
      it 'is invalid with admin profile' do
        admin_profile = create(:profile, :admin)
        student = build(:student, profile: admin_profile)
        expect(student).not_to be_valid
        expect(student.errors[:profile]).to include('must be a parent profile')
      end

      it 'is invalid with teacher profile' do
        teacher_profile = create(:profile, :teacher)
        student = build(:student, profile: teacher_profile)
        expect(student).not_to be_valid
        expect(student.errors[:profile]).to include('must be a parent profile')
      end
    end
  end

  describe 'factory' do
    it 'creates a valid student' do
      student = create(:student)
      expect(student).to be_valid
    end

    it 'creates a student with a parent profile' do
      student = create(:student)
      expect(student.profile).to be_present
      expect(student.profile.parent?).to be true
    end
  end

  describe 'global email uniqueness' do
    let(:existing_user) { create(:user, email: 'test@example.com') }
    let(:parent_profile) { create(:profile, :parent) }

    it 'prevents creating student with same email as existing user' do
      existing_user # create the user first

      student = build(:student, email: 'test@example.com', profile: parent_profile)
      expect(student).not_to be_valid
      expect(student.errors[:email]).to include('is already taken by a user account')
    end

    it 'allows creating student with unique email' do
      existing_user # create the user first

      student = build(:student, email: 'different@example.com', profile: parent_profile)
      expect(student).to be_valid
    end

    it 'prevents updating student email to match existing user email' do
      existing_user # create the user first
      student = create(:student, email: 'original@example.com', profile: parent_profile)

      student.email = 'test@example.com'
      expect(student).not_to be_valid
      expect(student.errors[:email]).to include('is already taken by a user account')
    end
  end

  describe 'student creation' do
    let(:parent_profile) { create(:profile, :parent) }

    it 'can be created with valid attributes' do
      student = build(:student,
                     email: 'student@example.com',
                     first_name: 'John',
                     last_name: 'Doe',
                     profile: parent_profile)

      expect(student).to be_valid
      expect(student.save).to be true
    end

    it 'cannot be created without a profile' do
      student = build(:student, profile: nil)
      expect(student).not_to be_valid
      expect(student.errors[:profile_id]).to include("can't be blank")
    end
  end
end
