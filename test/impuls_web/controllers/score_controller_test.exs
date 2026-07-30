defmodule ImpulsWeb.ScoreControllerTest do
  use ImpulsWeb.ConnCase

  import Impuls.ArcadeFixtures
  alias Impuls.Arcade.Score

  @create_attrs %{
    points: 42,
    player_name: "some player_name",
    turns: 42,
    duration_seconds: 42
  }
  @update_attrs %{
    points: 43,
    player_name: "some updated player_name",
    turns: 43,
    duration_seconds: 43
  }
  @invalid_attrs %{points: nil, player_name: nil, turns: nil, duration_seconds: nil}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all scores", %{conn: conn} do
      score_fixture(%{points: 50, player_name: "Runner One"})
      score_fixture(%{points: 500, player_name: "Runner Two"})

      conn = get(conn, ~p"/api/scores")
      scores = json_response(conn, 200)["data"]

      assert length(scores) == 2
      assert [%{"points" => 500}, %{"points" => 50}] = scores
    end
  end

  describe "create score" do
    test "renders score when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/scores", score: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/scores/#{id}")

      assert %{
               "id" => ^id,
               "duration_seconds" => 42,
               "player_name" => "some player_name",
               "points" => 42,
               "turns" => 42
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/scores", score: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update score" do
    setup [:create_score]

    test "renders score when data is valid", %{conn: conn, score: %Score{id: id} = score} do
      conn = put(conn, ~p"/api/scores/#{score}", score: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/scores/#{id}")

      assert %{
               "id" => ^id,
               "duration_seconds" => 43,
               "player_name" => "some updated player_name",
               "points" => 43,
               "turns" => 43
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, score: score} do
      conn = put(conn, ~p"/api/scores/#{score}", score: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete score" do
    setup [:create_score]

    test "deletes chosen score", %{conn: conn, score: score} do
      conn = delete(conn, ~p"/api/scores/#{score}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/scores/#{score}")
      end
    end
  end

  defp create_score(_) do
    score = score_fixture()

    %{score: score}
  end
end
