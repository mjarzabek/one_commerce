module Chat
  # Wszystkie ekrany modułu wymagają aktywnej licencji i dostępu do zakładki.
  class BaseController < InertiaController
    requires_module :chat
    requires_section :chat
  end
end
