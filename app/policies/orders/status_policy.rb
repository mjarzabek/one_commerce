module Orders
  # Statusy, które osoba widzi na liście i może ustawić zamówieniu.
  class StatusPolicy < ApplicationPolicy
    def assign? = user.present? && record.account_id == user.account_id && user.status?(record.id)

    class Scope < ApplicationPolicy::Scope
      def resolve
        scope = self.scope.where(account_id: user.account_id)
        user.all_statuses? ? scope : scope.where(id: user.allowed_status_ids)
      end
    end
  end
end
