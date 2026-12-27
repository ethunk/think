defmodule Think.Essays.Markdown do
  @moduledoc """
  Parses Markdown essay bodies into HTML using Earmark's AST.

  Supports:
  - Standard & GFM Markdown with smart typography (`smartypants: true`)
  - Academic footnotes (`[^1]` and `[^1]: ...`) with bidirectional links and a Notes heading
  - Automatic `id` slugging and Table of Contents extraction (`h2` and `h3`)
  - Automatic wrapping of `Works Cited`, `Bibliography`, or `References` sections
    for authentic hanging-indent styling
  - Word count & reading time estimation (excluding footnotes and bibliography)
  """

  @works_cited_headings MapSet.new([
                          "works cited",
                          "bibliography",
                          "references",
                          "sources",
                          "selected bibliography",
                          "literature cited"
                        ])

  @words_per_minute 225

  @type parsed :: %{
          html: String.t(),
          toc: [%{id: String.t(), text: String.t(), level: 2 | 3}],
          word_count: non_neg_integer(),
          reading_time: pos_integer(),
          has_footnotes: boolean(),
          has_works_cited: boolean()
        }

  @spec parse(String.t()) :: parsed()
  def parse(markdown) when is_binary(markdown) do
    # Earmark parses footnotes, GFM tables, smart quotes/em-dashes cleanly into an AST.
    {:ok, ast, _messages} =
      Earmark.Parser.as_ast(markdown,
        footnotes: true,
        gfm: true,
        smartypants: true,
        breaks: false
      )

    # First pass: add unique slug IDs to h2/h3 headings and build TOC entries
    {ast_with_ids, toc_rev, _used_ids} = add_heading_ids(ast, [], MapSet.new())
    toc = Enum.reverse(toc_rev)

    # Count prose words before wrapping bibliography/footnotes
    word_count = count_prose_words(ast_with_ids)
    reading_time = max(1, ceil(word_count / @words_per_minute))

    # Second pass: wrap Works Cited / Bibliography section and enhance footnotes block
    {transformed_ast, has_works_cited, has_footnotes} =
      structure_academic_sections(ast_with_ids)

    toc =
      if has_footnotes and not Enum.any?(toc, &(&1.id == "notes")) do
        toc ++ [%{id: "notes", text: "Notes", level: 2}]
      else
        toc
      end

    html = Earmark.Transform.transform(transformed_ast)

    %{
      html: html,
      toc: toc,
      word_count: word_count,
      reading_time: reading_time,
      has_footnotes: has_footnotes,
      has_works_cited: has_works_cited
    }
  end

  @doc """
  Renders inline Markdown (such as `*italics*`, `**bold**`, and smart punctuation)
  without wrapping the result in a `<p>` tag. Suitable for titles, subtitles, and abstracts.
  """
  @spec render_inline(String.t() | nil) :: String.t()
  def render_inline(nil), do: ""

  def render_inline(text) when is_binary(text) do
    case Earmark.Parser.as_ast(String.trim(text), smartypants: true, gfm: true) do
      {:ok, [{"p", _, children, _}], _} ->
        Earmark.Transform.transform(children) |> String.trim()

      {:ok, ast, _} ->
        Earmark.Transform.transform(ast) |> String.trim()

      _ ->
        text
    end
  end

  @doc """
  Strips inline Markdown syntax and returns plain text for `<title>`, meta tags,
  and copyable plain-text citations.
  """
  @spec strip_inline(String.t() | nil) :: String.t()
  def strip_inline(nil), do: ""

  def strip_inline(text) when is_binary(text) do
    case Earmark.Parser.as_ast(String.trim(text), smartypants: true, gfm: true) do
      {:ok, ast, _} ->
        ast
        |> extract_text()
        |> String.replace(~r/\s+([.,;:!?])/u, "\\1")
        |> String.replace(~r/\s+/u, " ")
        |> String.trim()

      _ ->
        text
    end
  end

  @doc """
  Converts heading or arbitrary text into a URL-safe anchor slug.
  """
  @spec slugify(String.t()) :: String.t()
  def slugify(text) when is_binary(text) do
    text
    |> String.downcase()
    |> String.replace(~r/[^\w\s-]/u, "")
    |> String.replace(~r/[\s_]+/u, "-")
    |> String.trim("-")
    |> case do
      "" -> "section"
      slug -> slug
    end
  end

  # ---------------------------------------------------------------------------
  # Heading IDs & TOC extraction
  # ---------------------------------------------------------------------------

  defp add_heading_ids(nodes, toc, used) when is_list(nodes) do
    Enum.reduce(nodes, {[], toc, used}, fn node, {acc, t, u} ->
      {new_node, t2, u2} = add_heading_id(node, t, u)
      {[new_node | acc], t2, u2}
    end)
    |> then(fn {rev, t, u} -> {Enum.reverse(rev), t, u} end)
  end

  defp add_heading_id({tag, attrs, children, meta}, toc, used) when tag in ["h2", "h3"] do
    plain = extract_text(children) |> String.trim()
    existing_id = find_attr(attrs, "id")
    base_slug = existing_id || slugify(plain)
    {unique_id, used2} = unique_slug(base_slug, used)

    attrs2 =
      attrs
      |> Enum.reject(fn {k, _} -> k == "id" end)
      |> Kernel.++([{"id", unique_id}])

    level = if tag == "h2", do: 2, else: 3
    toc2 = if plain == "", do: toc, else: [%{id: unique_id, text: plain, level: level} | toc]

    {{tag, attrs2, children, meta}, toc2, used2}
  end

  defp add_heading_id(other, toc, used), do: {other, toc, used}

  defp unique_slug(base, used) do
    if MapSet.member?(used, base) do
      unique_slug_counter(base, 2, used)
    else
      {base, MapSet.put(used, base)}
    end
  end

  defp unique_slug_counter(base, n, used) do
    candidate = "#{base}-#{n}"

    if MapSet.member?(used, candidate) do
      unique_slug_counter(base, n + 1, used)
    else
      {candidate, MapSet.put(used, candidate)}
    end
  end

  # ---------------------------------------------------------------------------
  # Works Cited & Footnotes structuring
  # ---------------------------------------------------------------------------

  defp structure_academic_sections(nodes) do
    do_structure(nodes, [], false, false, false)
  end

  # Not currently inside a Works Cited section
  defp do_structure([], acc, false, has_wc, has_fn) do
    {Enum.reverse(acc), has_wc, has_fn}
  end

  # Closing out an active Works Cited section at EOF
  defp do_structure([], acc, {:in_wc, heading, entries}, _has_wc, has_fn) do
    wc_node = build_works_cited_section(heading, Enum.reverse(entries))
    {Enum.reverse([wc_node | acc]), true, has_fn}
  end

  defp do_structure([node | rest], acc, false, has_wc, has_fn) do
    cond do
      works_cited_heading?(node) ->
        do_structure(rest, acc, {:in_wc, node, []}, true, has_fn)

      footnotes_div?(node) ->
        notes_node = enhance_footnotes_node(node)
        do_structure(rest, [notes_node | acc], false, has_wc, true)

      true ->
        do_structure(rest, [node | acc], false, has_wc, has_fn)
    end
  end

  defp do_structure([node | rest], acc, {:in_wc, heading, entries}, has_wc, has_fn) do
    cond do
      footnotes_div?(node) ->
        wc_node = build_works_cited_section(heading, Enum.reverse(entries))
        notes_node = enhance_footnotes_node(node)
        do_structure(rest, [notes_node, wc_node | acc], false, true, true)

      major_heading?(node) ->
        wc_node = build_works_cited_section(heading, Enum.reverse(entries))
        # Re-process current heading in case it starts another section
        do_structure([node | rest], [wc_node | acc], false, true, has_fn)

      true ->
        do_structure(rest, acc, {:in_wc, heading, [node | entries]}, has_wc, has_fn)
    end
  end

  defp build_works_cited_section(heading, entries) do
    {"section", [{"class", "works-cited"}, {"aria-label", "Works Cited"}],
     [heading, {"div", [{"class", "works-cited-entries"}], entries, %{}}], %{}}
  end

  defp enhance_footnotes_node({"div", attrs, children, meta}) do
    # Strip Earmark's bare <hr/> and add a semantic editorial heading
    cleaned_children =
      Enum.reject(children, fn
        {"hr", _, _, _} -> true
        _ -> false
      end)

    heading = {"h2", [{"id", "notes"}, {"class", "notes-heading"}], ["Notes"], %{}}

    attrs2 =
      attrs
      |> Enum.reject(fn {k, _} -> k == "class" end)
      |> Kernel.++([{"class", "footnotes"}, {"aria-label", "Footnotes"}])

    {"section", attrs2, [heading | cleaned_children], meta}
  end

  defp works_cited_heading?({"h2", _attrs, children, _meta}) do
    plain =
      extract_text(children)
      |> String.trim()
      |> String.downcase()
      |> String.trim_trailing(":")

    MapSet.member?(@works_cited_headings, plain)
  end

  defp works_cited_heading?(_), do: false

  defp major_heading?({tag, _, _, _}) when tag in ["h1", "h2"], do: true
  defp major_heading?(_), do: false

  defp footnotes_div?({"div", attrs, _children, _meta}) do
    find_attr(attrs, "class") == "footnotes"
  end

  defp footnotes_div?(_), do: false

  # ---------------------------------------------------------------------------
  # Word count & plain text helpers
  # ---------------------------------------------------------------------------

  defp count_prose_words(nodes) do
    {count, _skip} =
      Enum.reduce(nodes, {0, false}, fn node, {acc, skipping} ->
        cond do
          works_cited_heading?(node) ->
            {acc, true}

          footnotes_div?(node) ->
            {acc, skipping}

          skipping and major_heading?(node) ->
            {acc + word_count_node(node), false}

          skipping ->
            {acc, true}

          true ->
            {acc + word_count_node(node), false}
        end
      end)

    count
  end

  defp word_count_node(node) do
    node
    |> extract_text()
    |> String.split(~r/\s+/u, trim: true)
    |> length()
  end

  defp extract_text(text) when is_binary(text), do: text

  defp extract_text(nodes) when is_list(nodes) do
    Enum.map_join(nodes, " ", &extract_text/1)
  end

  defp extract_text({_tag, _attrs, children, _meta}) do
    extract_text(children)
  end

  defp extract_text(_), do: ""

  defp find_attr(attrs, key) do
    case List.keyfind(attrs, key, 0) do
      {^key, val} -> val
      nil -> nil
    end
  end
end
