# Ustawienia konta: osoby z dostępem do panelu i ich uprawnienia (tylko właściciel).
scope "settings", module: :accounts, as: :settings do
  resources :members, path: "users", only: %i[index create update destroy]
end
