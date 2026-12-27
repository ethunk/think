defmodule ThinkWeb.PageControllerTest do
  use ThinkWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Marginalia"
  end
end
