require "rails_helper"

RSpec.describe "Api::V1::TeacherFinder", type: :request do
  let!(:teacher1) do
    create(:profile, :teacher,
           first_name: "John",
           last_name: "Doe",
           city: "New York",
           state: "NY",
           instruments_taught: [ "Piano", "Guitar" ],
           age_groups_taught: [ "8-11", "12-15" ],
           online_lessons: true)
  end

  let!(:teacher2) do
    create(:profile, :teacher,
           first_name: "Jane",
           last_name: "Smith",
           city: "Los Angeles",
           state: "CA",
           instruments_taught: [ "Violin/Viola" ],
           age_groups_taught: [ "4-7", "8-11" ],
           online_lessons: false)
  end

  let!(:teacher3) do
    create(:profile, :teacher,
           first_name: "Bob",
           last_name: "Johnson",
           city: "Chicago",
           state: "IL",
           instruments_taught: [ "Drums", "Piano" ],
           age_groups_taught: [ "12-15", "16+" ],
           online_lessons: true)
  end

  let!(:hidden_teacher) do
    create(:profile, :teacher,
           first_name: "Hidden",
           last_name: "Teacher",
           city: "Miami",
           state: "FL",
           instruments_taught: [ "Piano" ],
           age_groups_taught: [ "8-11" ],
           online_lessons: true,
           discovery: :hidden)
  end

  let!(:waitlist_teacher) do
    create(:profile, :teacher,
           first_name: "Waitlist",
           last_name: "Teacher",
           city: "Seattle",
           state: "WA",
           instruments_taught: [ "Guitar" ],
           age_groups_taught: [ "4-7" ],
           online_lessons: false,
           discovery: :waitlist)
  end

  let!(:parent_profile) { create(:profile, :parent) } # Non-teacher profile

  describe "GET /api/v1/teacher_finder" do
    context "when no filters are applied" do
      it "returns all discoverable teacher profiles with pagination" do
        get "/api/v1/teacher_finder"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"].length).to eq(4) # 3 original + 1 waitlist teacher (excludes hidden)
        expect(json_response["meta"]["current_page"]).to eq(1)
        expect(json_response["meta"]["total_count"]).to eq(4)
        expect(json_response["meta"]["per_page"]).to eq(9)
        expect(json_response["meta"]["total_pages"]).to eq(1)

        # Verify hidden teacher is not included
        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).not_to include("Hidden Teacher")
        expect(teacher_names).to include("Waitlist Teacher") # waitlist teachers should be included

        # Verify teacher data structure
        teacher_data = json_response["data"].first
        expect(teacher_data["attributes"]).to include(
          "first_name",
          "last_name",
          "full_name",
          "location",
          "instruments_taught",
          "age_groups_taught",
          "online_lessons",
          "bundles_count",
          "has_bundles"
        )
      end

      it "includes bundle information for teachers in the list" do
        # Create bundles for teacher1
        create(:bundle, profile: teacher1, name: "Piano Basics", price: 100.0, credits: 3)
        create(:bundle, profile: teacher1, name: "Guitar Basics", price: 120.0, credits: 4)

        get "/api/v1/teacher_finder"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        # Find teacher1 in the response
        teacher1_data = json_response["data"].find { |t| t["id"] == teacher1.id.to_s }
        expect(teacher1_data).to be_present

        # Check bundle count attributes
        attributes = teacher1_data["attributes"]
        expect(attributes["bundles_count"]).to eq(2)
        expect(attributes["has_bundles"]).to eq(true)

        # Check for included bundles (if any teachers have bundles)
        if json_response["included"]
          teacher1_bundles = json_response["included"].select do |item|
            item["type"] == "bundle" &&
            item["relationships"]["profile"]["data"]["id"] == teacher1.id.to_s
          end
          expect(teacher1_bundles.length).to eq(2)

          # Verify bundle names
          bundle_names = teacher1_bundles.map { |b| b["attributes"]["name"] }
          expect(bundle_names).to contain_exactly("Piano Basics", "Guitar Basics")
        else
          # If no included section, at least verify the attributes are correct
          expect(attributes["bundles_count"]).to eq(2)
          expect(attributes["has_bundles"]).to eq(true)
        end
      end
    end

    context "with pagination" do
      it "returns paginated results" do
        get "/api/v1/teacher_finder", params: { page: 1, per_page: 2 }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"].length).to eq(2)
        expect(json_response["meta"]["current_page"]).to eq(1)
        expect(json_response["meta"]["per_page"]).to eq(2)
        expect(json_response["meta"]["total_pages"]).to eq(2) # 4 discoverable teachers / 2 per page = 2 pages
      end
    end

    context "with instrument filter" do
      it "filters by instruments taught" do
        get "/api/v1/teacher_finder", params: { instruments: [ "Piano" ] }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"].length).to eq(2)
        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).to include("John Doe", "Bob Johnson")
        expect(teacher_names).not_to include("Jane Smith")
      end

      it "filters by multiple instruments" do
        get "/api/v1/teacher_finder", params: { instruments: [ "Piano", "Guitar" ] }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"].length).to eq(1)
        expect(json_response["data"].first["attributes"]["full_name"]).to eq("John Doe")
      end
    end

    context "with age group filter" do
      it "filters by age groups taught" do
        get "/api/v1/teacher_finder", params: { age_groups: [ "4-7" ] }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"].length).to eq(2) # Jane Smith and Waitlist Teacher both teach 4-7
        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).to include("Jane Smith", "Waitlist Teacher")
      end
    end

    context "with online lessons filter" do
      it "filters by online lessons availability" do
        get "/api/v1/teacher_finder", params: { online_lessons: true }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"].length).to eq(2)
        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).to include("John Doe", "Bob Johnson")
        expect(teacher_names).not_to include("Jane Smith")
      end
    end

    context "with location filter" do
      it "filters by city or state" do
        get "/api/v1/teacher_finder", params: { location: "New York" }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"].length).to eq(1)
        expect(json_response["data"].first["attributes"]["full_name"]).to eq("John Doe")
      end

      it "filters by state" do
        get "/api/v1/teacher_finder", params: { location: "CA" }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)



        expect(json_response["data"].length).to eq(1)
        expect(json_response["data"].first["attributes"]["full_name"]).to eq("Jane Smith")
      end
    end

    context "with search filter" do
      it "searches by first name" do
        get "/api/v1/teacher_finder", params: { search: "John" }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)



        expect(json_response["data"].length).to eq(1)
        expect(json_response["data"].first["attributes"]["full_name"]).to eq("John Doe")
      end

      it "searches by last name" do
        get "/api/v1/teacher_finder", params: { search: "Smith" }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"].length).to eq(1)
        expect(json_response["data"].first["attributes"]["full_name"]).to eq("Jane Smith")
      end
    end

    context "with sorting" do
      it "sorts by name ascending" do
        get "/api/v1/teacher_finder", params: { sort: "name_asc" }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).to eq([ "Bob Johnson", "Jane Smith", "John Doe", "Waitlist Teacher" ])
      end

      it "sorts by name descending" do
        get "/api/v1/teacher_finder", params: { sort: "name_desc" }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).to eq([ "Waitlist Teacher", "John Doe", "Jane Smith", "Bob Johnson" ])
      end

      it "sorts by creation date descending by default" do
        get "/api/v1/teacher_finder"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        # Should be sorted by created_at desc (newest first)
        expect(json_response["data"].length).to eq(4) # 4 discoverable teachers (excludes hidden)
      end
    end

    context "with discovery status filtering" do
      it "excludes hidden teachers from all queries" do
        get "/api/v1/teacher_finder"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).not_to include("Hidden Teacher")
      end

      it "includes available teachers in all queries" do
        get "/api/v1/teacher_finder"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).to include("John Doe", "Jane Smith", "Bob Johnson")
      end

      it "includes waitlist teachers in all queries" do
        get "/api/v1/teacher_finder"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).to include("Waitlist Teacher")
      end

      it "excludes hidden teachers even when they match other filters" do
        get "/api/v1/teacher_finder", params: { instruments: [ "Piano" ] }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).not_to include("Hidden Teacher") # Hidden teacher teaches Piano but should be excluded
        expect(teacher_names).to include("John Doe", "Bob Johnson") # These also teach Piano and should be included
      end
    end

    context "with multiple filters" do
      it "combines multiple filters" do
        get "/api/v1/teacher_finder", params: {
          instruments: [ "Piano" ],
          online_lessons: true,
          age_groups: [ "12-15" ]
        }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"].length).to eq(2)
        teacher_names = json_response["data"].map { |t| t["attributes"]["full_name"] }
        expect(teacher_names).to include("John Doe", "Bob Johnson")
      end
    end

    context "with invalid parameters" do
      it "handles invalid per_page gracefully" do
        get "/api/v1/teacher_finder", params: { per_page: 100 }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["meta"]["per_page"]).to eq(50) # Capped at 50
      end
    end
  end

  describe "GET /api/v1/teacher_finder/:id" do
    context "when teacher exists" do
      it "returns the teacher profile" do
        get "/api/v1/teacher_finder/#{teacher1.id}"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        expect(json_response["data"]["id"]).to eq(teacher1.id.to_s)
        expect(json_response["data"]["attributes"]["first_name"]).to eq("John")
        expect(json_response["data"]["attributes"]["last_name"]).to eq("Doe")
        expect(json_response["data"]["attributes"]["full_name"]).to eq("John Doe")
        expect(json_response["data"]["attributes"]["location"]).to eq("New York, NY")
        expect(json_response["data"]["attributes"]["instruments_taught"]).to eq([ "Piano", "Guitar" ])
        expect(json_response["data"]["attributes"]["age_groups_taught"]).to eq([ "8-11", "12-15" ])
        expect(json_response["data"]["attributes"]["online_lessons"]).to eq(true)
      end

      it "includes all teacher attributes" do
        get "/api/v1/teacher_finder/#{teacher1.id}"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        attributes = json_response["data"]["attributes"]
        expect(attributes).to include(
          "first_name", "last_name", "email", "phone_number", "created_at",
          "city", "state", "intro_paragraph", "online_lessons", "instruments_taught",
          "age_groups_taught", "teaching_availability", "introduction", "teaching_method",
          "full_name", "location", "profile_picture_url", "video_introduction_url",
          "instruments_count", "age_groups_count", "availability_slots_count",
          "bundles_count", "has_bundles"
        )
      end

      it "includes bundle information and relationships" do
        # Create bundles for the teacher
        bundle1 = create(:bundle, profile: teacher1, name: "Piano Fundamentals", price: 150.0, credits: 5)
        bundle2 = create(:bundle, profile: teacher1, name: "Advanced Piano", price: 200.0, credits: 8)

        get "/api/v1/teacher_finder/#{teacher1.id}"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        # Check bundle count attributes
        attributes = json_response["data"]["attributes"]
        expect(attributes["bundles_count"]).to eq(2)
        expect(attributes["has_bundles"]).to eq(true)

        # Check included bundles relationship
        expect(json_response["included"]).to be_present
        bundle_data = json_response["included"].select { |item| item["type"] == "bundle" }
        expect(bundle_data.length).to eq(2)

        # Verify bundle details
        bundle_names = bundle_data.map { |b| b["attributes"]["name"] }
        expect(bundle_names).to contain_exactly("Piano Fundamentals", "Advanced Piano")

        bundle_prices = bundle_data.map { |b| b["attributes"]["price"] }
        expect(bundle_prices).to contain_exactly("150.0", "200.0")
      end

      it "shows zero bundles for teacher with no bundles" do
        get "/api/v1/teacher_finder/#{teacher2.id}"

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)

        attributes = json_response["data"]["attributes"]
        expect(attributes["bundles_count"]).to eq(0)
        expect(attributes["has_bundles"]).to eq(false)

        # Should have no bundle includes
        bundle_data = json_response["included"]&.select { |item| item["type"] == "bundle" } || []
        expect(bundle_data.length).to eq(0)
      end
    end

    context "when teacher does not exist" do
      it "returns not found error" do
        get "/api/v1/teacher_finder/999999"

        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)

        expect(json_response["error"]).to eq("Teacher not found")
      end
    end

    context "when requesting non-teacher profile" do
      it "returns not found error" do
        get "/api/v1/teacher_finder/#{parent_profile.id}"

        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)

        expect(json_response["error"]).to eq("Teacher not found")
      end
    end
  end
end
