defmodule ThinkWeb.AboutLive do
  use ThinkWeb, :live_view

  alias Think.Essays
  alias Think.Essays.Essay
  alias Think.Site

  @impl true
  def mount(_params, _session, socket) do
    essays = Essays.list_essays()
    facets = Essays.facets(essays)
    stats = Essays.stats(essays)

    {:ok,
     socket
     |> assign(:page_title, "About")
     |> assign(:current_path, "/about")
     |> assign(:site, Site.all())
     |> assign(:essays, essays)
     |> assign(:topics, facets.tags)
     |> assign(:stats, stats)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_path={@current_path}>
      <section class="pb-10 border-b border-[var(--rule)]">
        <p class="font-mono-meta text-[11px] tracking-[0.14em] uppercase text-[var(--accent)] mb-3">
          About
        </p>
        <h1 class="font-editorial text-4xl font-medium tracking-tight text-[var(--ink)]">
          {@site.author}
        </h1>
        <p class="mt-2 font-editorial italic text-lg text-[var(--ink-muted)]">
          {@site.program}, {@site.institution}
        </p>

        <p class="mt-6 font-editorial text-lg leading-relaxed text-[var(--ink)] max-w-2xl">
          {@site.bio}
        </p>

        <%= if @site.email do %>
          <p class="mt-6 text-sm text-[var(--ink-muted)]">
            <span class="font-mono-meta text-[11px] uppercase tracking-[0.12em] text-[var(--ink-subtle)] mr-2">
              Email
            </span>
            <span class="font-mono-meta text-xs text-[var(--ink)]">{@site.email}</span>
          </p>
        <% end %>

        <%= if @site.links != [] do %>
          <div class="mt-5 flex flex-wrap gap-5 text-sm">
            <a
              :for={link <- @site.links}
              href={link.url}
              class="text-[var(--accent)] underline underline-offset-4 decoration-[var(--rule)] hover:decoration-[var(--accent)] transition-colors"
            >
              {link.label}
            </a>
          </div>
        <% end %>
      </section>

      <%= if @site.research_interests != [] do %>
        <section class="py-8 border-b border-[var(--rule)]">
          <h2 class="font-mono-meta text-[11px] uppercase tracking-[0.14em] text-[var(--ink-subtle)] mb-4">
            Research Interests
          </h2>
          <div class="flex flex-wrap gap-2">
            <span
              :for={interest <- @site.research_interests}
              class="px-3 py-1 rounded-full text-xs border border-[var(--rule)] bg-[var(--bg-surface)] text-[var(--ink-muted)]"
            >
              {interest}
            </span>
          </div>
        </section>
      <% end %>

      <%= if @topics != [] do %>
        <section class="py-8 border-b border-[var(--rule)]">
          <h2 class="font-mono-meta text-[11px] uppercase tracking-[0.14em] text-[var(--ink-subtle)] mb-4">
            Browse by Topic
          </h2>
          <div class="flex flex-wrap gap-2.5">
            <.link
              :for={topic <- @topics}
              navigate={~p"/?topic=#{topic.value}"}
              class="px-3 py-1 rounded-full text-xs capitalize border border-[var(--rule)] bg-transparent text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--accent)] transition-colors"
            >
              {topic.value} <span class="ml-1 opacity-65">{topic.count}</span>
            </.link>
          </div>
        </section>
      <% end %>

      <%= if @essays != [] do %>
        <section class="py-8">
          <div class="flex items-baseline justify-between gap-4 mb-5">
            <h2 class="font-mono-meta text-[11px] uppercase tracking-[0.14em] text-[var(--ink-subtle)]">
              Selected Archive
            </h2>
            <span class="font-mono-meta text-[11px] text-[var(--ink-subtle)]">
              {@stats.essay_count} {if @stats.essay_count == 1, do: "essay", else: "essays"}
            </span>
          </div>

          <ul class="divide-y divide-[var(--rule)]">
            <li
              :for={essay <- @essays}
              class="py-4 flex flex-col sm:flex-row sm:items-baseline justify-between gap-1 sm:gap-6"
            >
              <.link
                navigate={~p"/essays/#{essay.slug}"}
                class="font-editorial text-lg text-[var(--ink)] hover:text-[var(--accent)] transition-colors"
              >
                {raw(Essay.inline_html(essay.title))}
              </.link>
              <span class="shrink-0 font-mono-meta text-xs text-[var(--ink-subtle)]">
                {Essay.formatted_date(essay)}
              </span>
            </li>
          </ul>
        </section>
      <% end %>
    </Layouts.app>
    """
  end
end
