defmodule ImpulsWeb.ScoreController do
  use ImpulsWeb, :controller

  alias Impuls.Arcade
  alias Impuls.Arcade.Score

  action_fallback ImpulsWeb.FallbackController

  def index(conn, _params) do
    scores = Arcade.list_scores()
    render(conn, :index, scores: scores)
  end

  def create(conn, %{"score" => score_params}) do
    with {:ok, %Score{} = score} <- Arcade.create_score(score_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/scores/#{score}")
      |> render(:show, score: score)
    end
  end

  def show(conn, %{"id" => id}) do
    score = Arcade.get_score!(id)
    render(conn, :show, score: score)
  end

  def update(conn, %{"id" => id, "score" => score_params}) do
    score = Arcade.get_score!(id)

    with {:ok, %Score{} = score} <- Arcade.update_score(score, score_params) do
      render(conn, :show, score: score)
    end
  end

  def delete(conn, %{"id" => id}) do
    score = Arcade.get_score!(id)

    with {:ok, %Score{}} <- Arcade.delete_score(score) do
      send_resp(conn, :no_content, "")
    end
  end
end
