FactoryBot.define do
  factory :bundle_credit_balance do
    profile { nil }
    bundle_purchase { nil }
    credits_remaining { 1 }
    credits_purchased { 1 }
    purchased_at { "2025-08-27 23:48:35" }
  end
end
