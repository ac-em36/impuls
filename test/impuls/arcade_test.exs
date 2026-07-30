defmodule Impuls.ArcadeTest do
  use Impuls.DataCase

  alias Impuls.Arcade

  describe "scores" do
    alias Impuls.Arcade.Score

    import Impuls.ArcadeFixtures

    @invalid_attrs %{points: nil, player_name: nil, turns: nil, duration_seconds: nil}

    test "list_scores/0 returns all scores" do
      score = score_fixture()
      assert Arcade.list_scores() == [score]
    end

    test "list_scores/0 returns highest scores first" do
      score_fixture(%{points: 100, player_name: "Runner One"})
      high_score = score_fixture(%{points: 400, player_name: "Runner Two"})

      assert [^high_score, _] = Arcade.list_scores()
    end

    test "get_score!/1 returns the score with given id" do
      score = score_fixture()
      assert Arcade.get_score!(score.id) == score
    end

    test "create_score/1 with valid data creates a score" do
      valid_attrs = %{
        points: 42,
        player_name: "some player_name",
        turns: 42,
        duration_seconds: 42
      }

      assert {:ok, %Score{} = score} = Arcade.create_score(valid_attrs)
      assert score.points == 42
      assert score.player_name == "some player_name"
      assert score.turns == 42
      assert score.duration_seconds == 42
    end

    test "create_score/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Arcade.create_score(@invalid_attrs)
    end

    test "create_score/1 trims and validates player names" do
      assert {:ok, %Score{} = score} =
               Arcade.create_score(%{
                 points: 120,
                 player_name: "  Pilot  ",
                 turns: 4,
                 duration_seconds: 8
               })

      assert score.player_name == "Pilot"

      assert {:error, %Ecto.Changeset{}} =
               Arcade.create_score(%{@invalid_attrs | player_name: "A"})
    end

    test "update_score/2 with valid data updates the score" do
      score = score_fixture()

      update_attrs = %{
        points: 43,
        player_name: "some updated player_name",
        turns: 43,
        duration_seconds: 43
      }

      assert {:ok, %Score{} = score} = Arcade.update_score(score, update_attrs)
      assert score.points == 43
      assert score.player_name == "some updated player_name"
      assert score.turns == 43
      assert score.duration_seconds == 43
    end

    test "update_score/2 with invalid data returns error changeset" do
      score = score_fixture()
      assert {:error, %Ecto.Changeset{}} = Arcade.update_score(score, @invalid_attrs)
      assert score == Arcade.get_score!(score.id)
    end

    test "delete_score/1 deletes the score" do
      score = score_fixture()
      assert {:ok, %Score{}} = Arcade.delete_score(score)
      assert_raise Ecto.NoResultsError, fn -> Arcade.get_score!(score.id) end
    end

    test "change_score/1 returns a score changeset" do
      score = score_fixture()
      assert %Ecto.Changeset{} = Arcade.change_score(score)
    end
  end
end
