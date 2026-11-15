# Kontekst bieżącego żądania: sesja, użytkownik, konto (tenant) i przynależność do konta (rola, uprawnienia).
class Current < ActiveSupport::CurrentAttributes
  attribute :session, :account, :membership
  delegate :user, to: :session, allow_nil: true
end
