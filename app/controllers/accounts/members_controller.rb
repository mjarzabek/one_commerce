module Accounts
  # Ustawienia › Użytkownicy: osoby z dostępem do konta, ich zakładki i statusy zamówień. Zarządza tylko właściciel.
  class MembersController < InertiaController
    before_action(only: %i[index create]) { authorize Membership }
    before_action :set_membership, only: %i[update destroy]

    def index
      render inertia: "core/settings/users", props: {
        members: Accounts.members(Current.account).map { member_json(_1) },
        sections: Membership::SECTIONS.map { |key, label| { key:, label: } },
        statusTree: status_tree
      }
    end

    def create
      membership = Accounts.add_member!(Current.account, **member_params, password: params[:password].to_s)
      redirect_to settings_members_path, notice: "Dodano osobę „#{membership.user.name}”."
    rescue InvalidMember => e
      redirect_to settings_members_path, inertia: { errors: e.errors }
    end

    def update
      Accounts.update_member!(@membership, **member_params, password: params[:password].to_s.presence)
      redirect_to settings_members_path, notice: "Zapisano osobę „#{@membership.user.name}”."
    rescue InvalidMember => e
      redirect_to settings_members_path, inertia: { errors: e.errors }
    end

    def destroy
      Accounts.remove_member!(@membership)
      redirect_to settings_members_path, notice: "Usunięto osobę „#{@membership.user.name}”."
    end

    private
      def set_membership
        @membership = Current.account.memberships.includes(:user).find(params[:id])
        authorize @membership
      end

      # `all_sections` / `all_statuses` = true - bez ograniczeń (nil), inaczej lista zaznaczonych.
      def member_params
        all = ->(key) { ActiveModel::Type::Boolean.new.cast(params[key]) != false }
        {
          name: params[:name].to_s.strip,
          email_address: params[:email_address].to_s,
          allowed_sections: all.(:all_sections) ? nil : Array(params[:allowed_sections]),
          allowed_status_ids: all.(:all_statuses) ? nil : Array(params[:allowed_status_ids])
        }
      end

      def member_json(membership)
        user = membership.user
        {
          id: membership.id, name: user.name, email_address: user.email_address, initials: user.initials,
          role: membership.role, self: user.id == Current.user.id,
          allowed_sections: membership.allowed_sections, allowed_status_ids: membership.allowed_status_ids
        }
      end

      # Wszystkie statusy konta w grupach - do wyboru dozwolonych statusów.
      def status_tree
        statuses = Orders::Status.where(account: Current.account).ordered.to_a
        status_json = ->(status) { { id: status.id, name: status.name, color: status.color } }
        {
          groups: Orders::StatusGroup.where(account: Current.account).ordered.filter_map do |group|
            members = statuses.select { _1.status_group_id == group.id }
            { id: group.id, name: group.name, statuses: members.map(&status_json) } if members.any?
          end,
          ungrouped: statuses.reject(&:status_group_id).map(&status_json)
        }
      end
  end
end
