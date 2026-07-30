defmodule ImpulsWeb.ScoreJSON do
  alias Impuls.Arcade.Score

  @doc """
  Renders a list of scores.
  """
  def index(%{scores: scores}) do
    %{data: for(score <- scores, do: data(score))}
  end

  @doc """
  Renders a single score.
  """
  def show(%{score: score}) do
    %{data: data(score)}
  end

  defp data(%Score{} = score) do
    %{
      id: score.id,
      player_name: score.player_name,
      points: score.points,
      turns: score.turns,
      duration_seconds: score.duration_seconds,
      inserted_at: score.inserted_at
    }
  end
end
