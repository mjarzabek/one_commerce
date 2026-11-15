# Uprawnienia osoby w koncie (Pundit). Użytkownikiem polityk jest Membership - rola i uprawnienia w bieżącym koncie.
#
#   class Orders::StatusesController < Orders::BaseController
#     requires_section :orders_settings
#   end
#
# Bez uprawnienia użytkownik zobaczy ekran „Brak dostępu”.
module Accounts
  module Authorization
    extend ActiveSupport::Concern

    included do
      include Pundit::Authorization

      rescue_from Pundit::NotAuthorizedError, with: :render_forbidden

      # W klasie (nie w module), bo Pundit::Authorization dołączony wyżej nadpisałby wersję z tego modułu.
      private def pundit_user = Current.membership
    end

    class_methods do
      def requires_section(key, **options)
        key = key.to_s
        raise ArgumentError, "Nieznana zakładka: #{key}" unless Membership::SECTIONS.key?(key)

        before_action(**options) { authorize key.to_sym, :access?, policy_class: SectionPolicy }
      end
    end

    private
      def render_forbidden
        render inertia: "core/forbidden", status: :forbidden
      end
  end
end
