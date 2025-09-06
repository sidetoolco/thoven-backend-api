require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'associations' do
    it { should have_many(:profiles).dependent(:destroy) }
  end

  describe 'validations' do
    subject { build(:user) }

    it { should validate_presence_of(:email) }
    it { should validate_uniqueness_of(:email).case_insensitive }
    it { should validate_presence_of(:password) }
    it { should validate_length_of(:password).is_at_least(6) }
  end

  describe 'devise modules' do
    it 'includes database_authenticatable' do
      expect(User.devise_modules).to include(:database_authenticatable)
    end

    it 'includes registerable' do
      expect(User.devise_modules).to include(:registerable)
    end

    it 'includes jwt_authenticatable' do
      expect(User.devise_modules).to include(:jwt_authenticatable)
    end
  end

  describe 'jti field' do
    let(:user) { create(:user) }

    it 'has a jti field' do
      expect(user.jti).to be_present
    end

    it 'has a unique jti' do
      user2 = create(:user)
      expect(user.jti).not_to eq(user2.jti)
    end
  end

  describe 'factory' do
    it 'creates a valid user' do
      user = build(:user)
      expect(user).to be_valid
    end
  end

  describe 'global email uniqueness' do
    let(:existing_student) { create(:student, email: 'test@example.com') }

    it 'prevents creating user with same email as existing student' do
      existing_student # create the student first

      user = build(:user, email: 'test@example.com')
      expect(user).not_to be_valid
      expect(user.errors[:email]).to include('is already taken by a student account')
    end

    it 'allows creating user with unique email' do
      existing_student # create the student first

      user = build(:user, email: 'different@example.com')
      expect(user).to be_valid
    end

    it 'prevents updating user email to match existing student email' do
      existing_student # create the student first
      user = create(:user, email: 'original@example.com')

      user.email = 'test@example.com'
      expect(user).not_to be_valid
      expect(user.errors[:email]).to include('is already taken by a student account')
    end
  end

  describe 'profiles association' do
    let(:user) { create(:user) }

    it 'can have multiple profiles' do
      profile1 = create(:profile, user: user)
      profile2 = create(:profile, user: user)

      expect(user.profiles).to include(profile1, profile2)
      expect(user.profiles.count).to eq(2)
    end

    it 'destroys associated profiles when user is destroyed' do
      profile = create(:profile, user: user)
      profile_id = profile.id

      expect { user.destroy }.to change(Profile, :count).by(-1)
      expect(Profile.find_by(id: profile_id)).to be_nil
    end
  end
end
