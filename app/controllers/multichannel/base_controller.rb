module Multichannel
  # Wszystkie ekrany modułu wymagają aktywnej licencji i dostępu do zakładki.
  class BaseController < InertiaController
    requires_module :multichannel
    requires_section :multichannel
  end
end
