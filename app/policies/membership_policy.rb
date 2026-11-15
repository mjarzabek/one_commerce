# Zarządzanie osobami konta - tylko owner. Ownera nie da się usunąć.
class MembershipPolicy < ApplicationPolicy
  def index? = owner?
  def create? = owner?
  def update? = owner? && same_account?
  def destroy? = owner? && same_account? && !record.owner?

  private
    def owner? = user.present? && user.owner?

    def same_account? = record.account_id == user.account_id
end
