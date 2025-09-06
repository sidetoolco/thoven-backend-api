FactoryBot.define do
  factory :bundle_purchase do
    profile { nil }
    bundle { nil }
    purchased_at { "2025-08-26 19:21:18" }
    credits_received { 1 }
    status { 1 }
    payment_reference { "MyString" }
  end
end
