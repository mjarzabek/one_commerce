module Orders
  # Zamówienia widoczne dla osoby: tylko w dozwolonych statusach (owner i osoby bez ograniczeń - wszystkie).
  class OrderPolicy < ApplicationPolicy
    def show? = same_account? && user.status?(record.status_id)
    def update? = show?

    class Scope < ApplicationPolicy::Scope
      def resolve
        scope = self.scope.where(account_id: user.account_id)
        user.all_statuses? ? scope : scope.where(status_id: user.allowed_status_ids)
      end
    end

    private
      def same_account? = user.present? && record.account_id == user.account_id
  end
end
