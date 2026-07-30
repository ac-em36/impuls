defmodule Impuls.Repo.Migrations.CreateScores do
  use Ecto.Migration

  def change do
    create table(:scores) do
      add :player_name, :string, null: false
      add :points, :integer, null: false
      add :turns, :integer, null: false
      add :duration_seconds, :integer, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:scores, [:points])
  end
end
