module Orders
  # Wspólna baza ekranów panelu zamówień: dostęp z panelem zamówień i domyślne statusy konta.
  class BaseController < InertiaController
    requires_orders_panel
    before_action { Orders.ensure_setup!(Current.account) }

    private
      # Zamówienia i statusy, które osoba widzi (Orders::OrderPolicy / Orders::StatusPolicy).
      def visible_orders = policy_scope(Order)

      def visible_statuses = policy_scope(Status)

      def redirect_with_errors(record, to: request.referer || orders_path)
        redirect_to to, inertia: { errors: inertia_errors(record) }
      end

      # Grupy ze statusami (w kolejności z ustawień) i statusy bez grupy - lista po lewej, selecty statusu, ustawienia.
      # `counts` - { status_id => liczba zamówień }. Domyślnie tylko statusy dostępne dla osoby (puste grupy znikają),
      # z `all: true` - wszystkie statusy konta (ustawienia).
      def status_tree(counts: nil, all: false)
        statuses = (all ? Status.where(account: Current.account) : visible_statuses).ordered.to_a
        status_json = lambda do |status|
          { id: status.id, name: status.name, color: status.color, default: status.default, status_group_id: status.status_group_id,
            count: counts&.fetch(status.id, 0) }.compact
        end
        {
          groups: StatusGroup.where(account: Current.account).ordered.filter_map do |group|
            members = statuses.select { _1.status_group_id == group.id }
            next if members.empty? && !all

            { id: group.id, name: group.name, statuses: members.map(&status_json) }
          end,
          ungrouped: statuses.reject(&:status_group_id).map(&status_json)
        }
      end

      # Kolejność po przeciągnięciu: `ids` w nowej kolejności (rekordy spoza `scope` są pomijane). `attrs` - dodatkowe
      # kolumny ustawiane razem z pozycją (np. grupa statusu). Pozycje od `start`; zwraca następną wolną.
      def apply_order(scope, ids, start: 0, **attrs)
        records = scope.where(id: ids).index_by(&:id)
        Array(ids).map(&:to_i).uniq.filter_map { records[_1] }.each.with_index(start) do |record, position|
          changes = { position:, **attrs }.reject { |key, value| record[key] == value }
          record.update_columns(changes) if changes.any?
        end
        start + records.size
      end
  end
end
