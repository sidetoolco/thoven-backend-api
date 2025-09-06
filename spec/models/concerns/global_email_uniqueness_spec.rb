require 'rails_helper'

RSpec.describe GlobalEmailUniqueness, type: :model do
  # Create a dummy class for testing the concern
  let(:dummy_class) do
    Class.new(ApplicationRecord) do
      self.table_name = 'users' # Use existing table for testing
      include GlobalEmailUniqueness

      devise :database_authenticatable, :validatable

      def self.name
        'DummyClass'
      end
    end
  end

  let(:dummy_instance) { dummy_class.new(email: 'test@example.com', password: 'password123') }

  describe 'concern inclusion' do
    it 'includes custom validation method' do
      expect(dummy_instance.private_methods).to include(:email_unique_globally)
    end

    it 'includes the validation in the model' do
      # Test that the concern adds a validation by checking if validation runs
      existing_user = create(:user, email: 'existing@example.com')
      instance = dummy_class.new(email: 'existing@example.com', password: 'password123')

      expect(instance).not_to be_valid
      expect(instance.errors[:email]).to include('is already taken by a user account')
    end
  end

  describe 'email validation behavior' do
    let(:existing_user) { create(:user, email: 'existing@example.com') }
    let(:existing_student) { create(:student, email: 'student@example.com') }

    context 'when email is blank' do
      it 'does not add global uniqueness errors' do
        instance = dummy_class.new(email: '', password: 'password123')
        instance.valid? # trigger validations

        # Should have presence error from Devise, but not our global uniqueness error
        expect(instance.errors[:email]).not_to include(a_string_matching(/already taken by/))
      end
    end

    context 'when email is unique across all models' do
      it 'does not add global uniqueness errors' do
        instance = dummy_class.new(email: 'unique@example.com', password: 'password123')
        instance.valid? # trigger validations

        expect(instance.errors[:email]).not_to include(a_string_matching(/already taken by/))
      end
    end

    context 'when email exists in another model' do
      it 'adds error for existing user email' do
        existing_user
        instance = dummy_class.new(email: 'existing@example.com', password: 'password123')
        instance.valid? # trigger validations

        expect(instance.errors[:email]).to include('is already taken by a user account')
      end

      it 'adds error for existing student email' do
        existing_student
        instance = dummy_class.new(email: 'student@example.com', password: 'password123')
        instance.valid? # trigger validations

        expect(instance.errors[:email]).to include('is already taken by a student account')
      end
    end
  end
end
