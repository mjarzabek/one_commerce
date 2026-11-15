# Przynależność użytkownika do konta wraz z rolą i uprawnieniami.
#
# Owner ma pełny dostęp i zarządza osobami. Member widzi zakładki z `allowed_sections` i zamówienia w statusach
# z `allowed_status_ids` (może też przenosić zamówienia tylko do tych statusów). NULL = bez ograniczeń.
class Membership < ApplicationRecord
  SECTIONS = {
    "orders" => "Zamówienia",
    "orders_settings" => "Ustawienia zamówień",
    "inventory" => "Produkty",
    "inventory_settings" => "Ustawienia produktów",
    "live" => "Live",
    "multichannel" => "MultiChannel",
    "chat" => "Chat"
  }.freeze

  belongs_to :account
  belongs_to :user

  enum :role, { owner: "owner", member: "member" }, default: :member, validate: true

  normalizes :allowed_sections, with: ->(keys) { keys.map(&:to_s).compact_blank.uniq & SECTIONS.keys }
  normalizes :allowed_status_ids, with: ->(ids) { ids.map(&:to_i).select(&:positive?).uniq }

  before_validation { self.allowed_sections = self.allowed_status_ids = nil if owner? }

  validates :user_id, uniqueness: { scope: :account_id }
  validate :statuses_belong_to_account

  def section?(key) = owner? || allowed_sections.nil? || allowed_sections.include?(key.to_s)

  def sections = SECTIONS.keys.select { section?(_1) }

  def all_statuses? = owner? || allowed_status_ids.nil?

  def status?(id) = all_statuses? || allowed_status_ids.include?(id.to_i)

  private
    def statuses_belong_to_account
      return if allowed_status_ids.blank?
      return if Orders::Status.where(account_id:, id: allowed_status_ids).count == allowed_status_ids.size

      errors.add(:allowed_status_ids, "zawierają nieznany status")
    end
end
