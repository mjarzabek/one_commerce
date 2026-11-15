require "rails_helper"

RSpec.describe Membership do
  let(:owner) { create(:user) }
  let(:account) { owner.accounts.first }

  before { Orders.ensure_setup!(account) }

  def member(**attrs) = create(:user, account:, role: :member, **attrs).memberships.sole

  it "bez ograniczeń daje wszystkie zakładki i statusy" do
    membership = member
    expect(membership.sections).to eq(Membership::SECTIONS.keys)
    expect(membership).to be_all_statuses
    expect(membership.status?(123)).to be(true)
  end

  it "ogranicza zakładki i statusy do zaznaczonych" do
    status = Orders.statuses(account).first
    membership = member(allowed_sections: %w[orders unknown], allowed_status_ids: [ status.id ])

    expect(membership.allowed_sections).to eq(%w[orders])
    expect(membership.section?(:orders)).to be(true)
    expect(membership.section?(:inventory)).to be(false)
    expect(membership.status?(status.id)).to be(true)
    expect(membership.status?(status.id + 1)).to be(false)
  end

  it "nie ogranicza właściciela" do
    membership = owner.memberships.sole
    membership.update!(allowed_sections: [], allowed_status_ids: [])
    expect(membership.reload.allowed_sections).to be_nil
    expect(membership.section?(:chat)).to be(true)
  end

  it "odrzuca statusy innego konta" do
    other = create(:account).tap { Orders.ensure_setup!(_1) }
    membership = account.memberships.build(user: create(:user), role: :member, allowed_status_ids: [ Orders.statuses(other).first.id ])
    expect(membership).not_to be_valid
    expect(membership.errors[:allowed_status_ids]).to be_present
  end
end
