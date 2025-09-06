require "rails_helper"

RSpec.describe Bundle, type: :model do
  describe "associations" do
    it { should belong_to(:profile) }
  end

  describe "validations" do
    subject { build(:bundle) }

    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:duration_value) }
    it { should validate_presence_of(:duration_unit) }
    it { should validate_presence_of(:price) }

    it { should validate_length_of(:name).is_at_most(255) }
    it { should validate_length_of(:description).is_at_most(1000) }

    it { should validate_numericality_of(:duration_value).is_greater_than(0) }
    it { should validate_numericality_of(:price).is_greater_than_or_equal_to(0) }

    describe "duration_unit validation" do
      it "accepts valid duration units" do
        Bundle::VALID_DURATION_UNITS.each do |unit|
          bundle = build(:bundle, duration_unit: unit)
          expect(bundle).to be_valid, "duration_unit #{unit} should be valid"
        end
      end

      it "rejects invalid duration units" do
        invalid_units = [ "seconds", "years", "decades", "invalid", "" ]
        invalid_units.each do |unit|
          bundle = build(:bundle, duration_unit: unit)
          expect(bundle).not_to be_valid, "duration_unit #{unit} should be invalid"
          expect(bundle.errors[:duration_unit]).to include("is not included in the list")
        end
      end
    end

    describe "description validation" do
      it "allows blank description" do
        bundle = build(:bundle, :without_description)
        expect(bundle).to be_valid
      end

      it "allows nil description" do
        bundle = build(:bundle, description: nil)
        expect(bundle).to be_valid
      end

      it "rejects description that is too long" do
        long_description = "a" * 1001
        bundle = build(:bundle, description: long_description)
        expect(bundle).not_to be_valid
        expect(bundle.errors[:description]).to include("is too long (maximum is 1000 characters)")
      end
    end
  end

  describe "scopes" do
    let!(:minutes_bundle) { create(:bundle, :minutes) }
    let!(:hours_bundle) { create(:bundle, :hours) }
    let!(:days_bundle) { create(:bundle, :days) }
    let!(:expensive_bundle) { create(:bundle, :expensive) }
    let!(:cheap_bundle) { create(:bundle, :cheap) }

    describe ".by_duration_unit" do
      it "filters bundles by duration unit" do
        expect(Bundle.by_duration_unit("minutes")).to include(minutes_bundle)
        expect(Bundle.by_duration_unit("minutes")).not_to include(hours_bundle)
        expect(Bundle.by_duration_unit("hours")).to include(hours_bundle)
        expect(Bundle.by_duration_unit("days")).to include(days_bundle)
      end
    end

    describe ".by_price_range" do
      it "filters bundles by price range" do
        expect(Bundle.by_price_range(0, 100)).to include(cheap_bundle)
        expect(Bundle.by_price_range(0, 100)).not_to include(expensive_bundle)
        expect(Bundle.by_price_range(500, 2000)).to include(expensive_bundle)
        expect(Bundle.by_price_range(500, 2000)).not_to include(cheap_bundle)
      end
    end

    describe ".by_teacher" do
      let(:teacher1) { create(:profile, :teacher) }
      let(:teacher2) { create(:profile, :teacher) }
      let!(:bundle1) { create(:bundle, profile: teacher1) }
      let!(:bundle2) { create(:bundle, profile: teacher2) }

      it "filters bundles by teacher profile" do
        expect(Bundle.by_teacher(teacher1.id)).to include(bundle1)
        expect(Bundle.by_teacher(teacher1.id)).not_to include(bundle2)
        expect(Bundle.by_teacher(teacher2.id)).to include(bundle2)
        expect(Bundle.by_teacher(teacher2.id)).not_to include(bundle1)
      end
    end
  end

  describe "instance methods" do
    describe "#duration_display" do
      it "returns human-readable duration" do
        bundle = build(:bundle, duration_value: 30, duration_unit: "minutes")
        expect(bundle.duration_display).to eq("30 minute")

        bundle = build(:bundle, duration_value: 2, duration_unit: "hours")
        expect(bundle.duration_display).to eq("2 hour")

        bundle = build(:bundle, duration_value: 1, duration_unit: "weeks")
        expect(bundle.duration_display).to eq("1 week")
      end
    end

    describe "#duration_in_minutes" do
      it "converts minutes to minutes" do
        bundle = build(:bundle, duration_value: 45, duration_unit: "minutes")
        expect(bundle.duration_in_minutes).to eq(45)
      end

      it "converts hours to minutes" do
        bundle = build(:bundle, duration_value: 2, duration_unit: "hours")
        expect(bundle.duration_in_minutes).to eq(120)
      end

      it "converts days to minutes" do
        bundle = build(:bundle, duration_value: 3, duration_unit: "days")
        expect(bundle.duration_in_minutes).to eq(3 * 24 * 60)
      end

      it "converts weeks to minutes" do
        bundle = build(:bundle, duration_value: 2, duration_unit: "weeks")
        expect(bundle.duration_in_minutes).to eq(2 * 7 * 24 * 60)
      end

      it "converts months to minutes (approximate)" do
        bundle = build(:bundle, duration_value: 1, duration_unit: "months")
        expect(bundle.duration_in_minutes).to eq(1 * 30 * 24 * 60)
      end

      it "returns 0 for invalid duration unit" do
        bundle = build(:bundle, duration_value: 10, duration_unit: "invalid")
        expect(bundle.duration_in_minutes).to eq(0)
      end
    end

    describe "#teacher_profile" do
      it "returns the associated profile" do
        profile = create(:profile, :teacher)
        bundle = build(:bundle, profile: profile)
        expect(bundle.teacher_profile).to eq(profile)
      end
    end

    describe "#teacher?" do
      it "returns true when profile is a teacher" do
        teacher_profile = create(:profile, :teacher)
        bundle = build(:bundle, profile: teacher_profile)
        expect(bundle.teacher?).to be true
      end

      it "returns false when profile is not a teacher" do
        parent_profile = create(:profile, :parent)
        bundle = build(:bundle, profile: parent_profile)
        expect(bundle.teacher?).to be false
      end
    end
  end

  describe "factory" do
    it "creates a valid bundle" do
      bundle = build(:bundle)
      expect(bundle).to be_valid
    end

    it "creates a bundle with teacher profile" do
      bundle = create(:bundle)
      expect(bundle.profile.teacher?).to be true
    end

    describe "traits" do
      it "creates bundle with minutes duration" do
        bundle = create(:bundle, :minutes)
        expect(bundle.duration_unit).to eq("minutes")
        expect(bundle.duration_value).to be_between(15, 120)
      end

      it "creates bundle with hours duration" do
        bundle = create(:bundle, :hours)
        expect(bundle.duration_unit).to eq("hours")
        expect(bundle.duration_value).to be_between(1, 8)
      end

      it "creates bundle with days duration" do
        bundle = create(:bundle, :days)
        expect(bundle.duration_unit).to eq("days")
        expect(bundle.duration_value).to be_between(1, 7)
      end

      it "creates bundle with weeks duration" do
        bundle = create(:bundle, :weeks)
        expect(bundle.duration_unit).to eq("weeks")
        expect(bundle.duration_value).to be_between(1, 12)
      end

      it "creates bundle with months duration" do
        bundle = create(:bundle, :months)
        expect(bundle.duration_unit).to eq("months")
        expect(bundle.duration_value).to be_between(1, 6)
      end

      it "creates bundle without description" do
        bundle = create(:bundle, :without_description)
        expect(bundle.description).to be_nil
      end

      it "creates expensive bundle" do
        bundle = create(:bundle, :expensive)
        expect(bundle.price).to be_between(500.0, 2000.0)
      end

      it "creates cheap bundle" do
        bundle = create(:bundle, :cheap)
        expect(bundle.price).to be_between(5.0, 50.0)
      end
    end
  end

  describe "edge cases" do
    it "handles zero price" do
      bundle = build(:bundle, price: 0)
      expect(bundle).to be_valid
    end

    it "handles very large duration values" do
      bundle = build(:bundle, duration_value: 999_999, duration_unit: "minutes")
      expect(bundle).to be_valid
    end

    it "handles very large prices" do
      bundle = build(:bundle, price: 999_999.99)
      expect(bundle).to be_valid
    end

    it "handles empty string description" do
      bundle = build(:bundle, description: "")
      expect(bundle).to be_valid
    end
  end
end
