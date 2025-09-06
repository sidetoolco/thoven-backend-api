require 'rails_helper'

RSpec.describe 'Api::V1::Students', type: :request do
  let(:parent_user) { create(:user, email: 'parent@example.com', password: 'password123') }
  let(:parent_profile) { create(:profile, :parent, user: parent_user) }
  let(:non_parent_user) { create(:user, email: 'regular@example.com', password: 'password123') }

  describe 'GET /api/v1/parents/students' do
    context 'with valid authentication and parent profile' do
      let!(:student1) { create(:student, profile: parent_profile, first_name: 'John', last_name: 'Doe') }
      let!(:student2) { create(:student, profile: parent_profile, first_name: 'Jane', last_name: 'Smith') }

      it 'returns all students belonging to the parent' do
        parent_user
        parent_profile

        # Login as parent to get JWT token
        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        # Request students
        get '/api/v1/parents/students', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response['message']).to eq('Students retrieved successfully.')
        expect(json_response['students']).to be_present
        expect(json_response['students']).to be_an(Array)
        expect(json_response['students'].size).to eq(2)

        # Check student data
        student_emails = json_response['students'].map { |s| s['email'] }
        expect(student_emails).to include(student1.email, student2.email)

        first_student = json_response['students'].find { |s| s['first_name'] == 'John' }
        expect(first_student['last_name']).to eq('Doe')
        expect(first_student['parent_profile']).to be_present
        expect(first_student['parent_profile']['id']).to eq(parent_profile.id)
      end
    end

    context 'with parent profile but no students' do
      it 'returns empty array' do
        parent_user
        parent_profile

        # Login as parent to get JWT token
        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        # Request students
        get '/api/v1/parents/students', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response['message']).to eq('Students retrieved successfully.')
        expect(json_response['students']).to be_an(Array)
        expect(json_response['students']).to be_empty
      end
    end

    context 'without authentication' do
      it 'returns authentication error' do
        get '/api/v1/parents/students'

        expect(response).to have_http_status(:unauthorized)
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Authentication required.')
        expect(json_response['errors']).to include('No authorization token provided')
      end
    end

    context 'with invalid token' do
      it 'returns authentication error' do
        get '/api/v1/parents/students', headers: { 'Authorization' => 'Bearer invalid-token' }

        expect(response).to have_http_status(:unauthorized)
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Invalid authentication token.')
        expect(json_response['errors']).to include('Token is invalid or expired')
      end
    end

    context 'with user without parent profile' do
      it 'returns forbidden error' do
        non_parent_user

        # Login as user without parent profile
        post '/api/v1/auth/login', params: {
          email: 'regular@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        # Try to access students
        get '/api/v1/parents/students', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:forbidden)
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Only parent users can access student information.')
        expect(json_response['errors']).to include('User must have a parent profile')
      end
    end

    context 'with students belonging to different parents' do
      let(:other_parent_user) { create(:user, email: 'other_parent@example.com', password: 'password123') }
      let(:other_parent_profile) { create(:profile, :parent, user: other_parent_user) }
      let!(:my_student) { create(:student, profile: parent_profile, first_name: 'My', last_name: 'Student') }
      let!(:other_student) { create(:student, profile: other_parent_profile, first_name: 'Other', last_name: 'Student') }

      it 'only returns students belonging to the authenticated parent' do
        parent_user
        parent_profile
        other_parent_user
        other_parent_profile

        # Login as first parent
        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        # Request students
        get '/api/v1/parents/students', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response['students']).to be_an(Array)
        expect(json_response['students'].size).to eq(1)

        returned_student = json_response['students'].first
        expect(returned_student['first_name']).to eq('My')
        expect(returned_student['last_name']).to eq('Student')
        expect(returned_student['email']).to eq(my_student.email)

        # Should not include other parent's student
        student_emails = json_response['students'].map { |s| s['email'] }
        expect(student_emails).not_to include(other_student.email)
      end
    end
  end
end
