FactoryBot.define do
  factory :account do
    sequence(:name) { |n| "Konto #{n}" }
  end

  factory :user do
    sequence(:name) { |n| "Użytkownik #{n}" }
    sequence(:email_address) { |n| "user#{n}@example.com" }
    password { "password123" }

    # Użytkownik z kontem (domyślnie rola: właściciel), opcjonalnymi modułami i uprawnieniami (dla roli member).
    transient do
      account { nil }
      modules { [] }
      role { :owner }
      allowed_sections { nil }
      allowed_status_ids { nil }
    end

    after(:create) do |user, ctx|
      account = ctx.account || create(:account)
      account.memberships.create!(user:, role: ctx.role, allowed_sections: ctx.allowed_sections, allowed_status_ids: ctx.allowed_status_ids)
      ctx.modules.each { |mod| Licensing.grant!(account, mod) }
    end
  end
end
