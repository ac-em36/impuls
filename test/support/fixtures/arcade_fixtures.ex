defmodule Impuls.ArcadeFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Impuls.Arcade` context.
  """

  @doc """
  Generate a score.
  """
  def score_fixture(attrs \\ %{}) do
    {:ok, score} =
      attrs
      |> Enum.into(%{
        duration_seconds: 42,
        player_name: "some player_name",
        points: 42,
        turns: 42
      })
      |> Impuls.Arcade.create_score()

    score
  end
end
