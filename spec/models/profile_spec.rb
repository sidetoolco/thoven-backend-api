require 'rails_helper'

RSpec.describe Profile, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
    it { should have_many(:students).dependent(:destroy) }
  end

  describe 'validations' do
    subject { build(:profile) }

    it { should validate_presence_of(:profile_type) }
    it { should validate_presence_of(:first_name) }
    it { should validate_presence_of(:last_name) }
    it { should validate_presence_of(:email) }

    describe 'profile_type validation' do
      it 'accepts valid profile types' do
        [ Profile::ADMIN, Profile::PARENT ].each do |type|
          profile = build(:profile, profile_type: type)
          expect(profile).to be_valid, "profile_type #{type} should be valid"
        end
        # Use :teacher trait for teacher profile
        teacher = build(:profile, :teacher)
        expect(teacher).to be_valid, "profile_type #{Profile::TEACHER} should be valid"
      end

      it 'rejects invalid profile types' do
        [ 0, 4, 10, -1, nil ].each do |type|
          profile = build(:profile, profile_type: type)
          expect(profile).not_to be_valid, "profile_type #{type} should be invalid"
        end
      end
    end

    describe 'email format validation' do
      it 'validates email format' do
        profile = build(:profile, email: 'invalid-email')
        expect(profile).not_to be_valid
        expect(profile.errors[:email]).to include('is invalid')
      end

      it 'accepts valid email format' do
        profile = build(:profile, email: 'test@example.com')
        expect(profile).to be_valid
      end
    end

    describe 'phone_number validation' do
      it 'allows blank phone number' do
        profile = build(:profile, phone_number: '')
        expect(profile).to be_valid
      end

      it 'allows nil phone number' do
        profile = build(:profile, phone_number: nil)
        expect(profile).to be_valid
      end

      it 'validates phone number format' do
        valid_phones = [ '+1234567890', '123-456-7890', '(123) 456-7890', '123 456 7890' ]
        valid_phones.each do |phone|
          profile = build(:profile, phone_number: phone)
          expect(profile).to be_valid, "#{phone} should be valid"
        end
      end

      it 'rejects invalid phone number format' do
        invalid_phones = [ 'abc123', '123-abc-7890', 'not-a-phone' ]
        invalid_phones.each do |phone|
          profile = build(:profile, phone_number: phone)
          expect(profile).not_to be_valid, "#{phone} should be invalid"
          expect(profile.errors[:phone_number]).to include('is not a valid phone number')
        end
      end
    end

    # Removed shoulda one-liner validations for address fields due to conditional presence
    it { should validate_length_of(:intro_paragraph).is_at_most(500) }

    context 'address and intro_paragraph validations' do
      it 'requires address fields for parent profiles' do
        profile = build(:profile, :parent, street_address: nil, city: nil, state: nil, zip_code: nil)
        expect(profile).not_to be_valid
        expect(profile.errors[:street_address]).to include("can't be blank")
        expect(profile.errors[:city]).to include("can't be blank")
        expect(profile.errors[:state]).to include("can't be blank")
        expect(profile.errors[:zip_code]).to include("can't be blank")
      end

      it 'does not require address fields for admin or teacher profiles' do
        admin = build(:profile, :admin, street_address: nil, city: nil, state: nil, zip_code: nil)
        teacher = build(:profile, :teacher, street_address: nil, city: nil, state: nil, zip_code: nil)
        expect(admin).to be_valid
        expect(teacher).to be_valid
      end

      it 'allows blank intro_paragraph' do
        profile = build(:profile, intro_paragraph: nil)
        expect(profile).to be_valid
      end

      it 'does not allow intro_paragraph longer than 500 chars' do
        profile = build(:profile, intro_paragraph: 'a' * 501)
        expect(profile).not_to be_valid
        expect(profile.errors[:intro_paragraph]).to include('is too long (maximum is 500 characters)')
      end
    end
  end

  describe 'constants' do
    it 'defines profile type constants' do
      expect(Profile::ADMIN).to eq(1)
      expect(Profile::PARENT).to eq(2)
      expect(Profile::TEACHER).to eq(3)
    end

    it 'defines profile types hash' do
      expect(Profile::PROFILE_TYPES).to eq({
        Profile::ADMIN => 'Admin',
        Profile::PARENT => 'Parent',
        Profile::TEACHER => 'Teacher'
      })
    end
  end

  describe 'discovery enum' do
    let(:teacher_profile) { create(:profile, :teacher) }

    it 'defines discovery enum values' do
      expect(Profile.discoveries).to eq({
        'available' => 0,
        'waitlist' => 1,
        'hidden' => 2
      })
    end

    it 'defaults to available discovery status' do
      expect(teacher_profile.discovery).to eq('available')
      expect(teacher_profile.available?).to be true
    end

    it 'allows setting discovery status to waitlist' do
      teacher_profile.waitlist!
      expect(teacher_profile.discovery).to eq('waitlist')
      expect(teacher_profile.waitlist?).to be true
    end

    it 'allows setting discovery status to hidden' do
      teacher_profile.hidden!
      expect(teacher_profile.discovery).to eq('hidden')
      expect(teacher_profile.hidden?).to be true
    end

    it 'provides correct predicate methods' do
      teacher_profile.available!
      expect(teacher_profile.available?).to be true
      expect(teacher_profile.waitlist?).to be false
      expect(teacher_profile.hidden?).to be false

      teacher_profile.waitlist!
      expect(teacher_profile.available?).to be false
      expect(teacher_profile.waitlist?).to be true
      expect(teacher_profile.hidden?).to be false

      teacher_profile.hidden!
      expect(teacher_profile.available?).to be false
      expect(teacher_profile.waitlist?).to be false
      expect(teacher_profile.hidden?).to be true
    end
  end

  describe 'scopes' do
    let!(:available_teacher) { create(:profile, :teacher, discovery: :available) }
    let!(:waitlist_teacher) { create(:profile, :teacher, discovery: :waitlist) }
    let!(:hidden_teacher) { create(:profile, :teacher, discovery: :hidden) }
    let!(:parent_profile) { create(:profile, :parent) }

    it 'teachers scope returns all teacher profiles' do
      teachers = Profile.teachers
      expect(teachers).to include(available_teacher, waitlist_teacher, hidden_teacher)
      expect(teachers).not_to include(parent_profile)
    end

    it 'discoverable_teachers scope excludes hidden teachers' do
      discoverable = Profile.discoverable_teachers
      expect(discoverable).to include(available_teacher, waitlist_teacher)
      expect(discoverable).not_to include(hidden_teacher, parent_profile)
    end
  end

  describe 'helper methods' do
    describe '#profile_type_name' do
      it 'returns correct name for admin' do
        profile = build(:profile, :admin)
        expect(profile.profile_type_name).to eq('Admin')
      end

      it 'returns correct name for parent' do
        profile = build(:profile, :parent)
        expect(profile.profile_type_name).to eq('Parent')
      end

      it 'returns correct name for teacher' do
        profile = build(:profile, :teacher)
        expect(profile.profile_type_name).to eq('Teacher')
      end
    end

    describe 'type checker methods' do
      it 'identifies admin profiles' do
        profile = build(:profile, :admin)
        expect(profile.admin?).to be true
        expect(profile.parent?).to be false
        expect(profile.teacher?).to be false
      end

      it 'identifies parent profiles' do
        profile = build(:profile, :parent)
        expect(profile.admin?).to be false
        expect(profile.parent?).to be true
        expect(profile.teacher?).to be false
      end

      it 'identifies teacher profiles' do
        profile = build(:profile, :teacher)
        expect(profile.admin?).to be false
        expect(profile.parent?).to be false
        expect(profile.teacher?).to be true
      end
    end
  end

  describe 'factory' do
    it 'creates a valid profile' do
      profile = build(:profile)
      expect(profile).to be_valid
    end

    it 'creates a valid profile without phone number' do
      profile = build(:profile, :without_phone)
      expect(profile).to be_valid
      expect(profile.phone_number).to be_nil
    end

    it 'creates valid profiles with different types' do
      admin = build(:profile, :admin)
      parent = build(:profile, :parent)
      teacher = build(:profile, :teacher)

      expect(admin).to be_valid
      expect(parent).to be_valid
      expect(teacher).to be_valid

      expect(admin.profile_type).to eq(Profile::ADMIN)
      expect(parent.profile_type).to eq(Profile::PARENT)
      expect(teacher.profile_type).to eq(Profile::TEACHER)
    end
  end

  describe 'students association' do
    let(:parent_profile) { create(:profile, :parent) }
    let(:admin_profile) { create(:profile, :admin) }
    let(:teacher_profile) { create(:profile, :teacher) }

    it 'allows parent profiles to have students' do
      student1 = create(:student, profile: parent_profile)
      student2 = create(:student, profile: parent_profile)

      expect(parent_profile.students).to include(student1, student2)
      expect(parent_profile.students.count).to eq(2)
    end

    it 'destroys associated students when parent profile is destroyed' do
      student = create(:student, profile: parent_profile)
      student_id = student.id

      expect { parent_profile.destroy }.to change(Student, :count).by(-1)
      expect(Student.find_by(id: student_id)).to be_nil
    end

    it 'prevents non-parent profiles from having students' do
      expect {
        create(:student, profile: admin_profile)
      }.to raise_error(ActiveRecord::RecordInvalid, /Profile must be a parent profile/)

      expect {
        create(:student, profile: teacher_profile)
      }.to raise_error(ActiveRecord::RecordInvalid, /Profile must be a parent profile/)
    end
  end

  describe 'teacher-specific fields and validations' do
    let(:teacher_profile) { build(:profile, :teacher) }

    it 'is valid with all required teacher fields' do
      expect(teacher_profile).to be_valid
    end

    it 'requires instruments_taught for teachers' do
      teacher_profile.instruments_taught = []
      expect(teacher_profile).not_to be_valid
      expect(teacher_profile.errors[:instruments_taught]).to be_present
    end

    it 'validates instruments_taught values' do
      teacher_profile.instruments_taught = [ "Piano", "Banjo" ]
      expect(teacher_profile).not_to be_valid
      expect(teacher_profile.errors[:instruments_taught]).to include(/invalid instruments/)
    end

    it 'requires age_groups_taught for teachers' do
      teacher_profile.age_groups_taught = []
      expect(teacher_profile).not_to be_valid
      expect(teacher_profile.errors[:age_groups_taught]).to be_present
    end

    it 'validates age_groups_taught values' do
      teacher_profile.age_groups_taught = [ "4-7", "20-25" ]
      expect(teacher_profile).not_to be_valid
      expect(teacher_profile.errors[:age_groups_taught]).to include(/invalid age groups/)
    end

    it 'validates teaching_availability structure' do
      teacher_profile.teaching_availability = [ "not a hash" ]
      expect(teacher_profile).not_to be_valid
      expect(teacher_profile.errors[:teaching_availability]).to include("entry 1 must be a hash")
    end

    it 'requires introduction for teachers' do
      teacher_profile.introduction = nil
      expect(teacher_profile).not_to be_valid
      expect(teacher_profile.errors[:introduction]).to be_present
    end

    it 'requires teaching_method for teachers' do
      teacher_profile.teaching_method = nil
      expect(teacher_profile).not_to be_valid
      expect(teacher_profile.errors[:teaching_method]).to be_present
    end
  end
end
