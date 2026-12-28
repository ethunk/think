defmodule Think.Site do
  @moduledoc """
  Central configuration for your personal essay journal.

  Update the values below to personalize the site masthead,
  author bio, and generated essay citations.
  """

  @config %{
    name: "Marginalia",
    tagline: "Graduate essays, seminar papers, and working notes.",
    author: "Eric Hunkler",
    program: "M.A. Candidate in Science and Religion",
    institution: "Biola University",
    location: "Colorado",
    email: "<first_name>.<last_name>@biola.edu",
    bio: "Engineer by training, coder by learning, servant at heart.",
    research_interests: [
      "Apologetics",
      "Philosophy",
      "Church History",
      "Theology"
    ],
    links: [],
    copyright_holder: "Eric Hunkler"
  }

  def get(key), do: Map.fetch!(@config, key)
  def all, do: @config
end
