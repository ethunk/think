defmodule Think.Essays do
  @moduledoc """
  Loads, caches, and queries graduate essays stored as Markdown files in `priv/essays/`.

  - In `:prod`, essays are parsed once at startup and cached in `:persistent_term`
    for zero-overhead reads.
  - In `:dev` and `:test`, essays are automatically reloaded whenever files in
    `priv/essays/` are added, edited, or removed.
  """

  require Logger
  alias Think.Essays.{Essay, Markdown}

  @cache_key {__MODULE__, :essays}
  @frontmatter_regex ~r/\A---\r?\n(.*?)\r?\n---\r?\n?(.*)\z/s

  @doc """
  Warms the essay cache (called during application startup).
  """
  @spec warm_cache!() :: :ok
  def warm_cache! do
    essays = load_all_from_disk()
    :persistent_term.put(@cache_key, essays)
    :ok
  end

  @doc """
  Returns all published essays (and drafts when `include_drafts: true`), sorted newest first.
  """
  @spec list_essays(keyword()) :: [Essay.t()]
  def list_essays(opts \\ []) do
    include_drafts = Keyword.get(opts, :include_drafts, show_drafts_by_default?())

    all_essays()
    |> maybe_filter_drafts(include_drafts)
    |> apply_filter(:course, opts[:course])
    |> apply_filter(:term, opts[:term])
    |> apply_filter(:tag, opts[:tag])
    |> apply_search(opts[:query])
  end

  @doc """
  Fetches a single essay by slug.
  """
  @spec get_essay(String.t(), keyword()) :: Essay.t() | nil
  def get_essay(slug, opts \\ []) when is_binary(slug) do
    include_drafts = Keyword.get(opts, :include_drafts, show_drafts_by_default?())

    all_essays()
    |> maybe_filter_drafts(include_drafts)
    |> Enum.find(&(&1.slug == slug))
  end

  @doc """
  Returns adjacent `{previous, next}` essays in chronological reading order (older/newer).
  """
  @spec adjacent_essays(String.t()) :: {Essay.t() | nil, Essay.t() | nil}
  def adjacent_essays(slug) do
    essays = list_essays()

    case Enum.find_index(essays, &(&1.slug == slug)) do
      nil ->
        {nil, nil}

      idx ->
        newer = if idx > 0, do: Enum.at(essays, idx - 1), else: nil
        older = Enum.at(essays, idx + 1)
        {older, newer}
    end
  end

  @doc """
  Computes filter facets (courses, terms, tags) with counts for the index page.
  """
  @spec facets([Essay.t()]) :: %{
          courses: [%{value: String.t(), label: String.t(), count: pos_integer()}],
          terms: [%{value: String.t(), count: pos_integer()}],
          tags: [%{value: String.t(), count: pos_integer()}]
        }
  def facets(essays \\ list_essays()) do
    courses =
      essays
      |> Enum.map(fn e -> {e.course_code || e.course, Essay.course_label(e)} end)
      |> Enum.reject(fn {val, _} -> is_nil(val) or val == "" end)
      |> Enum.frequencies()
      |> Enum.map(fn {{value, label}, count} -> %{value: value, label: label, count: count} end)
      |> Enum.sort_by(& &1.label)

    terms =
      essays
      |> Enum.map(& &1.term)
      |> Enum.reject(&(is_nil(&1) or &1 == ""))
      |> Enum.frequencies()
      |> Enum.map(fn {value, count} -> %{value: value, count: count} end)
      |> Enum.sort_by(&term_sort_key(&1.value), :desc)

    tags =
      essays
      |> Enum.flat_map(& &1.tags)
      |> Enum.frequencies()
      |> Enum.map(fn {value, count} -> %{value: value, count: count} end)
      |> Enum.sort_by(fn t -> {-t.count, t.value} end)

    %{courses: courses, terms: terms, tags: tags}
  end

  @doc """
  Groups essays by course for the About / Coursework page.
  """
  @spec essays_by_course() :: [{String.t(), String.t() | nil, [Essay.t()]}]
  def essays_by_course do
    list_essays()
    |> Enum.group_by(fn e -> Essay.course_label(e) || "Independent Essays" end)
    |> Enum.map(fn {label, essays} ->
      term = essays |> Enum.map(& &1.term) |> Enum.reject(&is_nil/1) |> List.first()
      {label, term, essays}
    end)
    |> Enum.sort_by(fn {label, term, _} -> {term_sort_key(term || ""), label} end, :desc)
  end

  @doc """
  Returns summary statistics across the archive.
  """
  @spec stats([Essay.t()]) :: %{
          essay_count: non_neg_integer(),
          course_count: non_neg_integer(),
          total_words: non_neg_integer(),
          avg_reading_time: non_neg_integer()
        }
  def stats(essays \\ list_essays()) do
    essay_count = length(essays)

    course_count =
      essays
      |> Enum.map(&(&1.course_code || &1.course))
      |> Enum.reject(&is_nil/1)
      |> Enum.uniq()
      |> length()

    total_words = Enum.sum(Enum.map(essays, & &1.word_count))

    avg_reading_time =
      if essay_count == 0 do
        0
      else
        essays |> Enum.map(& &1.reading_time) |> Enum.sum() |> div(essay_count) |> max(1)
      end

    %{
      essay_count: essay_count,
      course_count: course_count,
      total_words: total_words,
      avg_reading_time: avg_reading_time
    }
  end

  # ---------------------------------------------------------------------------
  # Loading & Parsing
  # ---------------------------------------------------------------------------

  @doc false
  def essays_dir do
    Application.app_dir(:think, "priv/essays")
  end

  defp all_essays do
    if reload_on_request?() do
      load_all_from_disk()
    else
      case :persistent_term.get(@cache_key, nil) do
        nil ->
          essays = load_all_from_disk()
          :persistent_term.put(@cache_key, essays)
          essays

        essays ->
          essays
      end
    end
  end

  defp load_all_from_disk do
    dir = essays_dir()

    if File.dir?(dir) do
      dir
      |> Path.join("*.md")
      |> Path.wildcard()
      |> Enum.map(&parse_file/1)
      |> Enum.reject(&is_nil/1)
      |> Enum.sort_by(fn e -> {e.date, e.slug} end, fn {d1, s1}, {d2, s2} ->
        case Date.compare(d1, d2) do
          :gt -> true
          :lt -> false
          :eq -> s1 <= s2
        end
      end)
    else
      Logger.warning("Essays directory not found: #{dir}")
      []
    end
  end

  @doc """
  Parses a single Markdown file into an `%Essay{}` struct.
  """
  @spec parse_file(Path.t()) :: Essay.t() | nil
  def parse_file(path) do
    slug = Path.basename(path, ".md")
    raw = File.read!(path)

    {meta, body} = split_frontmatter(raw, path)
    parsed = Markdown.parse(body)

    %Essay{
      slug: Map.get(meta, "slug") || slug,
      title: Map.get(meta, "title") || humanize_slug(slug),
      subtitle: blank_to_nil(Map.get(meta, "subtitle")),
      course: blank_to_nil(Map.get(meta, "course")),
      course_code: blank_to_nil(Map.get(meta, "course_code")),
      term: blank_to_nil(Map.get(meta, "term")),
      date: parse_date(Map.get(meta, "date")),
      abstract: blank_to_nil(Map.get(meta, "abstract")),
      citation_style: blank_to_nil(Map.get(meta, "citation_style")),
      tags: normalize_tags(Map.get(meta, "tags")),
      draft: Map.get(meta, "draft", false) == true,
      body_html: parsed.html,
      toc: parsed.toc,
      word_count: parsed.word_count,
      reading_time: parsed.reading_time,
      has_footnotes: parsed.has_footnotes,
      has_works_cited: parsed.has_works_cited,
      source_path: path
    }
  rescue
    error ->
      Logger.error("Failed to parse essay #{path}: #{Exception.message(error)}")
      nil
  end

  defp split_frontmatter(raw, path) do
    case Regex.run(@frontmatter_regex, raw) do
      [_, yaml_str, body] ->
        case YamlElixir.read_from_string(yaml_str) do
          {:ok, map} when is_map(map) ->
            {map, body}

          {:ok, _} ->
            {%{}, body}

          {:error, reason} ->
            Logger.warning("Invalid YAML frontmatter in #{path}: #{inspect(reason)}")
            {%{}, body}
        end

      nil ->
        {%{}, raw}
    end
  end

  defp parse_date(%Date{} = date), do: date

  defp parse_date(value) when is_binary(value) do
    case Date.from_iso8601(String.trim(value)) do
      {:ok, date} -> date
      _ -> Date.utc_today()
    end
  end

  defp parse_date(_), do: Date.utc_today()

  defp normalize_tags(tags) when is_list(tags) do
    tags
    |> Enum.map(&to_string/1)
    |> Enum.map(&String.trim/1)
    |> Enum.map(&String.downcase/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp normalize_tags(tag) when is_binary(tag) do
    tag
    |> String.split(",", trim: true)
    |> normalize_tags()
  end

  defp normalize_tags(_), do: []

  defp blank_to_nil(nil), do: nil

  defp blank_to_nil(str) when is_binary(str) do
    case String.trim(str) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp blank_to_nil(other), do: to_string(other)

  defp humanize_slug(slug) do
    slug
    |> String.split(["-", "_"], trim: true)
    |> Enum.map_join(" ", &String.capitalize/1)
  end

  # ---------------------------------------------------------------------------
  # Filtering helpers
  # ---------------------------------------------------------------------------

  defp maybe_filter_drafts(essays, true), do: essays
  defp maybe_filter_drafts(essays, false), do: Enum.reject(essays, & &1.draft)

  defp apply_filter(essays, _key, nil), do: essays
  defp apply_filter(essays, _key, ""), do: essays

  defp apply_filter(essays, :course, course) do
    target = String.downcase(String.trim(course))

    Enum.filter(essays, fn e ->
      match_val?(e.course_code, target) or match_val?(e.course, target)
    end)
  end

  defp apply_filter(essays, :term, term) do
    target = String.downcase(String.trim(term))
    Enum.filter(essays, &match_val?(&1.term, target))
  end

  defp apply_filter(essays, :tag, tag) do
    target = String.downcase(String.trim(tag))
    Enum.filter(essays, &(target in &1.tags))
  end

  defp apply_search(essays, nil), do: essays
  defp apply_search(essays, ""), do: essays

  defp apply_search(essays, query) do
    q = String.downcase(String.trim(query))

    Enum.filter(essays, fn e ->
      [e.title, e.subtitle, e.abstract, e.course, e.course_code, e.term | e.tags]
      |> Enum.reject(&is_nil/1)
      |> Enum.any?(&String.contains?(String.downcase(&1), q))
    end)
  end

  defp match_val?(nil, _target), do: false
  defp match_val?(val, target), do: String.downcase(val) == target

  defp term_sort_key(term) when is_binary(term) do
    year =
      case Regex.run(~r/\b(19|20)\d{2}\b/, term) do
        [y | _] -> String.to_integer(y)
        _ -> 0
      end

    season =
      cond do
        String.contains?(String.downcase(term), "winter") -> 1
        String.contains?(String.downcase(term), "spring") -> 2
        String.contains?(String.downcase(term), "summer") -> 3
        String.contains?(String.downcase(term), "fall") -> 4
        String.contains?(String.downcase(term), "autumn") -> 4
        true -> 0
      end

    {year, season, term}
  end

  defp reload_on_request? do
    Application.get_env(:think, :reload_essays, false)
  end

  defp show_drafts_by_default? do
    Application.get_env(:think, :show_drafts, false)
  end
end
