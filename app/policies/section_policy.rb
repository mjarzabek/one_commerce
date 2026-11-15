# Dostęp do zakładki panelu (klucze z Membership::SECTIONS). Owner widzi wszystkie.
class SectionPolicy < ApplicationPolicy
  def access? = user.present? && user.section?(record)
end
