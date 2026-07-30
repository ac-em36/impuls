defmodule Impuls.Arcade.Score do
  use Ecto.Schema
  import Ecto.Changeset

  schema "scores" do
    field :player_name, :string
    field :points, :integer
    field :turns, :integer
    field :duration_seconds, :integer

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(score, attrs) do
    score
    |> cast(attrs, [:player_name, :points, :turns, :duration_seconds])
    |> validate_required([:player_name, :points, :turns, :duration_seconds])
    |> update_change(:player_name, &String.trim/1)
    |> validate_length(:player_name, min: 2, max: 32)
    |> validate_number(:points, greater_than_or_equal_to: 0, less_than_or_equal_to: 999_999)
    |> validate_number(:turns, greater_than: 0)
    |> validate_number(:duration_seconds, greater_than: 0, less_than_or_equal_to: 3_600)
  end
end
