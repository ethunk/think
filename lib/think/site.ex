defmodule Think.Site do
  @moduledoc """
  Central configuration for your personal essay journal.

  Update the values below to personalize the site masthead,
  author bio, and generated essay citations.
  """

  @config %{
    name: "Marginalia",
    tagline: "Graduate essays, seminar papers, and working notes.",
    author: "Your Name",
    program: "M.A. Candidate in Graduate Studies",
    institution: "Your University",
    location: "Your City",
    email: "you@example.edu",
    bio: """
    This is an archive of long-form essays and seminar papers written during my graduate coursework.
    Each piece is preserved alongside its original footnotes, working bibliography, and course context.
    """,
    research_interests: [
      "Intellectual History",
      "Philosophy of Technology",
      "Media Theory",
      "Critical Epistemology"
    ],
    links: [
      %{label: "Email", url: "mailto:you@example.edu"},
      %{label: "Curriculum Vitae", url: "#"},
      %{label: "ORCID", url: "#"}
    ],
    copyright_holder: "Your Name"
  }

  def get(key), do: Map.fetch!(@config, key)
  def all, do: @config
end
