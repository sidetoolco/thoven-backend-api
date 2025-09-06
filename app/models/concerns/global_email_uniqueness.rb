module GlobalEmailUniqueness
  extend ActiveSupport::Concern

  included do
    validate :email_unique_globally
  end

  private

  def email_unique_globally
    return unless email.present?

    models_to_check = [ User, Student ] - [ self.class ]

    models_to_check.each do |model|
      if model.exists?(email: email)
        errors.add(:email, "is already taken by a #{model.name.downcase} account")
        break
      end
    end
  end
end
