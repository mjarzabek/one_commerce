# Operacje domeny accounts.
module Accounts
  # Błędy formularza osoby w formacie Inertia: { "email_address" => ["…"], "allowed_status_ids" => ["…"] }.
  class InvalidMember < StandardError
    attr_reader :errors

    def initialize(errors)
      @errors = errors
      super(errors.values.flatten.to_sentence)
    end
  end

  # Zwraca konto, w kontekście którego działa użytkownik.
  # MVP: pierwsze konto użytkownika; przełącznik kont dojdzie później.
  def self.default_account_for(user)
    user&.accounts&.order(:created_at)&.first
  end

  # Uwierzytelnia token API i zwraca [konto, token] albo nil.
  def self.authenticate_api_token(raw)
    token = ApiToken.find_by_raw(raw)
    return unless token

    token.touch(:last_used_at)
    [ token.account, token ]
  end

  # Tworzy konto z właścicielem (rejestracja, seedy).
  def self.create_with_owner!(account_name:, user_name:, email_address:, password:)
    ApplicationRecord.transaction do
      account = Account.create!(name: account_name)
      user = User.create!(name: user_name, email_address:, password:)
      account.memberships.create!(user:, role: :owner)
      account
    end
  end

  def self.issue_api_token!(account:, name:, scopes: [])
    ApiToken.issue!(account:, name:, scopes:)
  end

  # Osoby konta: owner na początku, dalej alfabetycznie.
  def self.members(account)
    account.memberships.includes(:user).sort_by { [ _1.owner? ? 0 : 1, _1.user.name.downcase ] }
  end

  # Dodaje osobę (rola member) z hasłem startowym. `allowed_*` = nil - bez ograniczeń.
  # Przy błędach rzuca InvalidMember.
  def self.add_member!(account, name:, email_address:, password:, allowed_sections: nil, allowed_status_ids: nil)
    user = User.new(name:, email_address:, password:)
    membership = account.memberships.build(user:, role: :member, allowed_sections:, allowed_status_ids:)
    errors = member_errors(user, membership, password_required: true)
    raise InvalidMember, errors if errors.any?

    ApplicationRecord.transaction do
      user.save!
      membership.save!
    end
    membership
  end

  # Dane i uprawnienia osoby. Puste hasło - bez zmiany; nowe hasło wylogowuje osobę ze wszystkich sesji.
  # Uprawnień ownera nie da się ograniczyć (model je czyści).
  def self.update_member!(membership, name:, email_address:, password: nil, allowed_sections: nil, allowed_status_ids: nil)
    user = membership.user
    user.assign_attributes(name:, email_address:)
    user.password = password if password.present?
    membership.assign_attributes(allowed_sections:, allowed_status_ids:)
    errors = member_errors(user, membership)
    raise InvalidMember, errors if errors.any?

    ApplicationRecord.transaction do
      user.sessions.destroy_all if password.present?
      user.save!
      membership.save!
    end
    membership
  end

  # Usuwa osobę z konta (nie ownera). Użytkownik bez innych kont znika razem z sesjami.
  def self.remove_member!(membership)
    raise ArgumentError, "Nie można usunąć właściciela konta" if membership.owner?

    ApplicationRecord.transaction do
      user = membership.user
      membership.destroy!
      user.destroy! unless user.memberships.exists?
    end
  end

  def self.member_errors(user, membership, password_required: false)
    user.valid?
    membership.valid?
    errors = {}
    user.errors.each do |error|
      next if error.attribute == :email_address && error.type == :taken
      next if error.attribute.to_s.start_with?("password")

      (errors[error.attribute.to_s] ||= []) << error.message.upcase_first
    end
    (errors["email_address"] ||= []) << "Użytkownik z tym e-mailem już istnieje" if user.errors.added?(:email_address, :taken, value: user.email_address)
    errors["password"] = [ "Hasło musi mieć od 8 do 72 znaków" ] if (password_required || user.password.present?) && !user.password.to_s.length.between?(8, 72)
    membership.errors.each do |error|
      next if error.attribute == :user

      (errors[error.attribute.to_s] ||= []) << error.message.upcase_first
    end
    errors
  end
  private_class_method :member_errors
end
