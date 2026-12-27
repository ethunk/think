defmodule ThinkWeb.SiteLiveTest do
  use ThinkWeb.ConnCase, async: true
  import Phoenix.LiveViewTest

  test "renders home archive and filters essays by topic", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")

    assert html =~ "Marginalia"
    assert html =~ "The Archive and the Algorithmic Gaze"
    assert html =~ "Friction as an Ethical Good"

    # Filter to ethics topic — should show Arendt essay, hide Archive essay
    html =
      view
      |> element("section[aria-label='Filter essays by topic'] button", "ethics")
      |> render_click()

    assert_patch(view, ~p"/?topic=ethics")
    assert html =~ "Friction as an Ethical Good"
    refute html =~ "The Archive and the Algorithmic Gaze"

    # Clicking All restores full archive
    html =
      view
      |> element("section[aria-label='Filter essays by topic'] button", "All")
      |> render_click()

    assert_patch(view, ~p"/")
    assert html =~ "The Archive and the Algorithmic Gaze"
  end

  test "renders essay reading view with TOC, footnotes, Works Cited, and citation card", %{
    conn: conn
  } do
    {:ok, _view, html} = live(conn, ~p"/essays/archive-and-algorithmic-gaze")

    assert html =~ "The Archive and the Algorithmic Gaze"
    assert html =~ "On this page"
    assert html =~ "works-cited"
    assert html =~ "footnotes"
    assert html =~ "Cite this essay"
    assert html =~ "Stoler"
  end

  test "renders about page with topics and archive", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/about")

    assert html =~ "About"
    assert html =~ "Browse by Topic"
    assert html =~ "Selected Archive"
  end

  test "health endpoint returns ok JSON", %{conn: conn} do
    conn = get(conn, ~p"/health")
    assert json_response(conn, 200) == %{"status" => "ok", "app" => "think"}
  end
end
