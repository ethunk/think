defmodule ThinkWeb.SiteLiveTest do
  use ThinkWeb.ConnCase, async: true
  import Phoenix.LiveViewTest

  test "renders home archive and filters essays by topic", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")

    assert html =~ "Marginalia"
    assert html =~ "Agrippa’s Trilemma and Moderate Foundationalism"
    assert html =~ "Against Augustine’s View of Original Sin"

    # Filter to foundationalism topic — should show Epistemology essay, hide Original Sin essay
    html =
      view
      |> element("section[aria-label='Filter essays by topic'] button", "foundationalism")
      |> render_click()

    assert_patch(view, ~p"/?topic=foundationalism")
    assert html =~ "Agrippa’s Trilemma and Moderate Foundationalism"
    refute html =~ "Against Augustine’s View of Original Sin"

    # Clicking All restores full archive
    html =
      view
      |> element("section[aria-label='Filter essays by topic'] button", "All")
      |> render_click()

    assert_patch(view, ~p"/")
    assert html =~ "Against Augustine’s View of Original Sin"
  end

  test "renders essay reading view with TOC, footnotes, Bibliography, and citation card", %{
    conn: conn
  } do
    {:ok, _view, html} = live(conn, ~p"/essays/epistemology-research-paper")

    assert html =~ "Agrippa’s Trilemma and Moderate Foundationalism"
    assert html =~ "On this page"
    assert html =~ "works-cited"
    assert html =~ "footnotes"
    assert html =~ "Cite this essay"
    assert html =~ "Alston"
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
