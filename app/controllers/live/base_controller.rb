module Live
  # Wszystkie ekrany modułu wymagają aktywnej licencji i dostępu do zakładki.
  class BaseController < InertiaController
    requires_module :live
    requires_section :live
  end
end
