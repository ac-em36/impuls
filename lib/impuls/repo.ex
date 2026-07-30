defmodule Impuls.Repo do
  use Ecto.Repo,
    otp_app: :impuls,
    adapter: Ecto.Adapters.Postgres
end
