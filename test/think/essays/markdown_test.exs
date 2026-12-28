defmodule Think.Essays.MarkdownTest do
  use ExUnit.Case, async: true

  alias Think.Essays.Markdown

  test "extracts TOC entries and assigns unique heading IDs" do
    md = """
    ## Introduction

    Some opening prose.

    ### A Subsection

    More detail.

    ## Introduction

    Duplicate heading text should get a unique slug.
    """

    parsed = Markdown.parse(md)

    assert parsed.toc == [
             %{id: "introduction", text: "Introduction", level: 2},
             %{id: "a-subsection", text: "A Subsection", level: 3},
             %{id: "introduction-2", text: "Introduction", level: 2}
           ]

    assert parsed.html =~ ~s(id="introduction")
    assert parsed.html =~ ~s(id="a-subsection")
    assert parsed.html =~ ~s(id="introduction-2")
    assert parsed.word_count > 10
    assert parsed.reading_time >= 1
  end

  test "renders footnotes with a semantic Notes heading and TOC entry" do
    md = """
    A scholarly claim needs support.[^1]

    [^1]: Arendt, *The Human Condition*, 52.
    """

    parsed = Markdown.parse(md)

    assert parsed.has_footnotes
    assert parsed.html =~ ~s(class="footnote")
    assert parsed.html =~ ~s(class="footnotes")
    assert parsed.html =~ ~s(id="notes")
    assert parsed.html =~ "Arendt"
    assert Enum.any?(parsed.toc, &(&1.id == "notes" and &1.text == "Notes"))
  end

  test "wraps Works Cited section for hanging-indent styling and excludes it from word count" do
    md = """
    ## Argument

    One two three four five.

    ## Works Cited

    Arendt, Hannah. *The Human Condition*. Chicago: University of Chicago Press, 1998.

    Grafton, Anthony. *The Footnote: A Curious History*. Cambridge: Harvard University Press, 1997.
    """

    parsed = Markdown.parse(md)

    assert parsed.has_works_cited
    assert parsed.html =~ ~s(class="works-cited")
    assert parsed.html =~ ~s(class="works-cited-entries")
    # 1 (Argument) + 5 (One two three four five.) = 6
    assert parsed.word_count == 6
  end

  test "renders and strips inline Markdown for essay titles and abstracts" do
    raw = "Review/Description: Athanasius, *On the Incarnation*"

    assert Markdown.render_inline(raw) ==
             "Review/Description: Athanasius, <em>On the Incarnation</em>"

    assert Markdown.strip_inline(raw) == "Review/Description: Athanasius, On the Incarnation"
  end
end
