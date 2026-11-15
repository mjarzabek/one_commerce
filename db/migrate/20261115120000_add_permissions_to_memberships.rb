# Uprawnienia osoby w koncie: zakładki i statusy zamówień. NULL = bez ograniczeń (wszystkie).
class AddPermissionsToMemberships < ActiveRecord::Migration[8.1]
  def up
    add_column :memberships, :allowed_sections, :string, array: true
    add_column :memberships, :allowed_status_ids, :bigint, array: true
    execute "UPDATE memberships SET role = 'member' WHERE role = 'admin'"
  end

  def down
    remove_column :memberships, :allowed_sections
    remove_column :memberships, :allowed_status_ids
  end
end
