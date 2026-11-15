require "rails_helper"

RSpec.describe "Polityki uprawnień" do
  let(:owner) { create(:user) }
  let(:account) { owner.accounts.first }
  let(:owner_membership) { owner.memberships.sole }

  before { Orders.ensure_setup!(account) }

  def member(**attrs) = create(:user, account:, role: :member, **attrs).memberships.sole

  describe SectionPolicy do
    it "przepuszcza owner i osoby z zakładką" do
      expect(described_class.new(owner_membership, :inventory)).to be_access
      expect(described_class.new(member(allowed_sections: %w[orders]), :orders)).to be_access
      expect(described_class.new(member(allowed_sections: %w[orders]), :inventory)).not_to be_access
      expect(described_class.new(nil, :orders)).not_to be_access
    end
  end

  describe Orders::OrderPolicy do
    let(:new_status) { Orders.statuses(account).find_by!(name: "Nowe") }
    let(:sent_status) { Orders.statuses(account).find_by!(name: "Wysłane") }
    let!(:order) do
      Orders.create_from(account:, source: :manual, customer: { name: "Jan" }, items: [ { name: "X", quantity: 1, unit_price_cents: 100 } ])
    end

    it "zawęża zamówienia do dozwolonych statusów" do
      restricted = member(allowed_status_ids: [ sent_status.id ])

      expect(Orders::OrderPolicy::Scope.new(owner_membership, Orders::Order).resolve).to contain_exactly(order)
      expect(Orders::OrderPolicy::Scope.new(restricted, Orders::Order).resolve).to be_empty
      expect(described_class.new(restricted, order)).not_to be_show

      Orders.change_status!(order, sent_status)
      expect(Orders::OrderPolicy::Scope.new(restricted, Orders::Order).resolve).to contain_exactly(order)
      expect(described_class.new(restricted, order.reload)).to be_show
    end

    it "nie pokazuje zamówień innego konta" do
      other = create(:user).memberships.sole
      expect(Orders::OrderPolicy::Scope.new(other, Orders::Order).resolve).to be_empty
      expect(described_class.new(other, order)).not_to be_show
    end

    it "zawęża statusy do ustawienia" do
      restricted = member(allowed_status_ids: [ new_status.id ])
      expect(Orders::StatusPolicy::Scope.new(restricted, Orders::Status).resolve).to contain_exactly(new_status)
      expect(Orders::StatusPolicy.new(restricted, sent_status)).not_to be_assign
    end
  end

  describe MembershipPolicy do
    it "pozwala zarządzać osobami tylko właścicielowi" do
      someone = member
      expect(described_class.new(owner_membership, Membership)).to be_index
      expect(described_class.new(owner_membership, someone)).to be_update
      expect(described_class.new(owner_membership, someone)).to be_destroy
      expect(described_class.new(owner_membership, owner_membership)).not_to be_destroy
      expect(described_class.new(someone, Membership)).not_to be_index
      expect(described_class.new(someone, someone)).not_to be_update
    end
  end
end
