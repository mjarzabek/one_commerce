module Inventory
  # Zakładka „Zestawy” listy produktów - na razie zapowiedź, zestawy jeszcze nie istnieją.
  class BundlesController < BaseController
    requires_section :inventory

    def index
      render inertia: "core/inventory/bundles/index"
    end
  end
end
