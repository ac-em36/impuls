defmodule ImpulsWeb.PageControllerTest do
  use ImpulsWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    response = html_response(conn, 200)

    assert response =~ "Impuls"
    assert response =~ "api-scores-link"
  end
end
