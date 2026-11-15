require "rails_helper"

RSpec.describe "Ustawienia › Użytkownicy", type: :request do
  let(:owner) { create(:user, modules: [ :live ]) }
  let(:account) { owner.accounts.first }

  before { Orders.ensure_setup!(account) }

  context "jako właściciel" do
    before { sign_in(owner) }

    it "pokazuje osoby, zakładki i statusy" do
      get "/settings/users"

      expect_inertia.to render_component("core/settings/users")
      expect(inertia.props[:members].sole).to include("role" => "owner", "self" => true)
      expect(inertia.props[:sections].map { _1[:key] }).to eq(Membership::SECTIONS.keys)
      expect(inertia.props[:statusTree][:groups]).to be_present
    end

    it "dodaje osobę z ograniczeniami" do
      status = Orders.statuses(account).first

      post "/settings/users", params: { name: "Ola", email_address: "ola@example.com", password: "password123",
                                        all_sections: false, allowed_sections: %w[orders], all_statuses: false, allowed_status_ids: [ status.id ] }

      expect(response).to redirect_to("/settings/users")
      membership = account.memberships.joins(:user).find_by!(users: { email_address: "ola@example.com" })
      expect(membership).to have_attributes(role: "member", allowed_sections: %w[orders], allowed_status_ids: [ status.id ])
    end

    it "domyślnie daje dostęp do wszystkiego" do
      post "/settings/users", params: { name: "Ola", email_address: "ola@example.com", password: "password123", all_sections: true, all_statuses: true }

      membership = account.memberships.joins(:user).find_by!(users: { email_address: "ola@example.com" })
      expect(membership).to have_attributes(allowed_sections: nil, allowed_status_ids: nil)
    end

    it "zwraca błędy przy zajętym e-mailu i krótkim haśle" do
      post "/settings/users", params: { name: "Ola", email_address: owner.email_address, password: "x" }

      expect(response).to redirect_to("/settings/users")
      follow_redirect!
      expect(inertia.props[:errors]).to include("email_address" => [ "Użytkownik z tym e-mailem już istnieje" ], "password" => be_present)
    end

    it "edytuje osobę, zmienia hasło i ją wylogowuje" do
      user = create(:user, account:, role: :member)
      user.sessions.create!
      membership = user.memberships.sole

      patch "/settings/users/#{membership.id}", params: { name: "Nowe imię", email_address: user.email_address, password: "newpassword1",
                                                          all_sections: false, allowed_sections: %w[inventory], all_statuses: true }

      expect(membership.reload.allowed_sections).to eq(%w[inventory])
      expect(user.reload.name).to eq("Nowe imię")
      expect(user.authenticate("newpassword1")).to be_truthy
      expect(user.sessions).to be_empty
    end

    it "usuwa osobę, ale nie właściciela" do
      user = create(:user, account:, role: :member)

      delete "/settings/users/#{user.memberships.sole.id}"
      expect(User.exists?(user.id)).to be(false)

      delete "/settings/users/#{owner.memberships.sole.id}"
      expect(response).to have_http_status(:forbidden)
      expect(owner.memberships.reload).to be_present
    end
  end

  it "nie wpuszcza osób bez roli właściciela" do
    member = create(:user, account:, role: :member)
    sign_in(member)

    get "/settings/users"
    expect(response).to have_http_status(:forbidden)
    expect_inertia.to render_component("core/forbidden")

    post "/settings/users", params: { name: "X", email_address: "x@example.com", password: "password123" }
    expect(response).to have_http_status(:forbidden)
    expect(User.exists?(email_address: "x@example.com")).to be(false)
  end
end
