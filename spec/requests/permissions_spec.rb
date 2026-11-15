require "rails_helper"

RSpec.describe "Uprawnienia osób", type: :request do
  let(:owner) { create(:user, modules: [ :live ]) }
  let(:account) { owner.accounts.first }

  before { Orders.ensure_setup!(account) }

  def status(name) = Orders.statuses(account).find_by!(name:)

  def create_order(name)
    Orders.create_from(account:, source: :manual, customer: { name: }, items: [ { name: "X", quantity: 1, unit_price_cents: 100 } ])
  end

  def sign_in_member(**attrs)
    sign_in(create(:user, account:, role: :member, **attrs))
  end

  describe "zakładki" do
    it "blokuje zakładki spoza uprawnień i udostępnia resztę" do
      sign_in_member(allowed_sections: %w[orders inventory])

      get "/orders"
      expect(response).to have_http_status(:ok)
      expect(inertia.props[:permissions]).to eq("owner" => false, "sections" => %w[orders inventory])

      get "/inventory"
      expect(response).to have_http_status(:ok)

      [ "/orders/settings/statuses", "/inventory/settings/general", "/inventory/settings/warehouses", "/live" ].each do |path|
        get path
        expect(response).to have_http_status(:forbidden), path
        expect_inertia.to render_component("core/forbidden")
      end
    end

    it "najpierw sprawdza licencję modułu" do
      sign_in_member(allowed_sections: %w[chat])

      get "/chat"
      expect_inertia.to render_component("core/module_locked")
    end

    it "właściciel ma wszystkie zakładki" do
      sign_in(owner)

      get "/orders/settings/statuses"
      expect(response).to have_http_status(:ok)
      expect(inertia.props[:permissions]).to eq("owner" => true, "sections" => Membership::SECTIONS.keys)
    end
  end

  describe "statusy zamówień" do
    let!(:visible) { create_order("Widoczne").tap { Orders.change_status!(_1, status("Wysłane")) } }
    let!(:hidden) { create_order("Ukryte") }

    before { sign_in_member(allowed_status_ids: [ status("Wysłane").id, status("Dostarczone").id ]) }

    it "pokazuje tylko zamówienia i statusy z uprawnień" do
      get "/orders"

      expect(inertia.props[:totalCount]).to eq(1)
      names = inertia.props[:statusTree][:groups].flat_map { _1[:statuses] }.map { _1[:name] } + inertia.props[:statusTree][:ungrouped].map { _1[:name] }
      expect(names).to contain_exactly("Wysłane", "Dostarczone")

      inertia_load_deferred_props(:list)
      expect(inertia.props[:orders].map { _1.dig("customer", "name") }).to eq([ "Widoczne" ])
    end

    it "nie otwiera zamówienia w niedozwolonym statusie" do
      get "/orders/#{hidden.id}"
      expect(response).to have_http_status(:not_found)

      get "/orders/#{visible.id}"
      expect(response).to have_http_status(:ok)
    end

    it "pozwala zmienić status tylko na dozwolony" do
      patch "/orders/#{visible.id}/status", params: { status_id: status("Dostarczone").id }
      expect(visible.reload.status).to eq(status("Dostarczone"))

      patch "/orders/#{visible.id}/status", params: { status_id: status("Nowe").id }
      expect(response).to have_http_status(:not_found)
      expect(visible.reload.status).to eq(status("Dostarczone"))
    end

    it "akcje masowe nie ruszają ukrytych zamówień" do
      post "/orders/bulk", params: { operation: "status", status_id: status("Dostarczone").id, all: true }
      expect(visible.reload.status).to eq(status("Dostarczone"))
      expect(hidden.reload.status).to eq(status("Nowe"))

      post "/orders/bulk", params: { operation: "status", status_id: status("Wysłane").id, ids: [ hidden.id ] }
      expect(hidden.reload.status).to eq(status("Nowe"))
    end
  end
end
