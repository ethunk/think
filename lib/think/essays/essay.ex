defmodule Think.Essays.Essay do
  @moduledoc """
  Represents a single graduate essay parsed from a Markdown file in `priv/essays/`.
  """

  @enforce_keys [:slug, :title, :date, :body_html]
  defstruct [
    :slug,
    :title,
    :subtitle,
    :course,
    :course_code,
    :term,
    :date,
    :abstract,
    :citation_style,
    :body_html,
    :source_path,
    tags: [],
    toc: [],
    word_count: 0,
    reading_time: 1,
    has_footnotes: false,
    has_works_cited: false,
    draft: false
  ]

  @type toc_item :: %{id: String.t(), text: String.t(), level: 2 | 3}

  @type t :: %__MODULE__{
          slug: String.t(),
          title: String.t(),
          subtitle: String.t() | nil,
          course: String.t() | nil,
          course_code: String.t() | nil,
          term: String.t() | nil,
          date: Date.t(),
          abstract: String.t() | nil,
          citation_style: String.t() | nil,
          body_html: String.t(),
          source_path: String.t() | nil,
          tags: [String.t()],
          toc: [toc_item()],
          word_count: non_neg_integer(),
          reading_time: pos_integer(),
          has_footnotes: boolean(),
          has_works_cited: boolean(),
          draft: boolean()
        }

  @doc """
  Formats a combined course label such as `"PHIL 612 · Philosophy of Technology"`.
  """
  @spec course_label(t()) :: String.t() | nil
  def course_label(%__MODULE__{course_code: code, course: course})
      when is_binary(code) and code != "" and is_binary(course) and course != "" do
    "#{code} · #{course}"
  end

  def course_label(%__MODULE__{course_code: code}) when is_binary(code) and code != "", do: code

  def course_label(%__MODULE__{course: course}) when is_binary(course) and course != "",
    do: course

  def course_label(_), do: nil

  @doc """
  Formats the essay's publication date for display (e.g., `"December 14, 2025"`).
  """
  @spec formatted_date(t()) :: String.t()
  def formatted_date(%__MODULE__{date: %Date{} = date}) do
    Calendar.strftime(date, "%B %-d, %Y")
  end

  @doc """
  Renders inline Markdown (e.g. `*On the Incarnation*`) for essay metadata fields.
  """
  @spec inline_html(String.t() | nil) :: String.t()
  def inline_html(text), do: Think.Essays.Markdown.render_inline(text)

  @doc """
  Returns plain text stripped of inline Markdown for `<title>`, meta descriptions, and citations.
  """
  @spec plain_text(String.t() | nil) :: String.t()
  def plain_text(text), do: Think.Essays.Markdown.strip_inline(text)

  @doc """
  Generates a simple Chicago-style web citation for copying.
  """
  @spec citation_text(t(), module()) :: String.t()
  def citation_text(%__MODULE__{} = essay, site \\ Think.Site) do
    author = site.get(:author)
    site_name = site.get(:name)
    date_str = formatted_date(essay)
    title = plain_text(essay.title)
    subtitle = if essay.subtitle, do: ": #{plain_text(essay.subtitle)}", else: ""

    course_part =
      case course_label(essay) do
        nil -> ""
        label -> " Written for #{label}#{if essay.term, do: " (#{essay.term})", else: ""}."
      end

    ~s(#{author}. "#{title}#{subtitle}." #{site_name}, #{date_str}.#{course_part})
  end
end
