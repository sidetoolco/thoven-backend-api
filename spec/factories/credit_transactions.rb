FactoryBot.define do
  factory :credit_transaction do
    profile { nil }
    credit_balance { nil }
    amount { 1 }
    transaction_type { 1 }
    description { "MyString" }
    bundle_purchase { nil }
  end
end
