defmodule ImpulsWeb.PageController do
  use ImpulsWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
