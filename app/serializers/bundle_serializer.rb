class BundleSerializer
  include JSONAPI::Serializer

  attributes :name, :duration_value, :duration_unit, :price, :credits, :description, :instruments, :created_at, :updated_at

  # Computed attributes
  attribute :duration_display do |bundle|
    bundle.duration_display
  end

  attribute :duration_in_minutes do |bundle|
    bundle.duration_in_minutes
  end

  attribute :price_dollars do |bundle|
    bundle.price.to_f
  end

  attribute :credits_display do |bundle|
    bundle.credits_display
  end

  attribute :price_per_credit do |bundle|
    bundle.price_per_credit
  end

  attribute :total_estimated_hours do |bundle|
    bundle.total_estimated_hours
  end

  attribute :estimated_hours_per_credit do |bundle|
    bundle.estimated_hours_per_credit
  end

  attribute :instruments_list do |bundle|
    bundle.instruments_list
  end

  attribute :instruments_display do |bundle|
    bundle.instruments_display
  end

  attribute :instruments_display_names do |bundle|
    # Return the display names for frontend
    bundle.class.keys_to_display_names(bundle.instruments_list)
  end

  attribute :has_instruments do |bundle|
    bundle.instruments_list.any?
  end

  # Relationships
  belongs_to :profile, serializer: ProfileSerializer

  # Teacher information
  attribute :teacher_name do |bundle|
    "#{bundle.profile.first_name} #{bundle.profile.last_name}"
  end

  attribute :teacher_email do |bundle|
    bundle.profile.email
  end
end
