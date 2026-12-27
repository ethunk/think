defmodule ThinkWeb.EssayLive do
  use ThinkWeb, :live_view

  alias Think.Essays
  alias Think.Essays.Essay
  alias Think.Site

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :site, Site.all())}
  end

  @impl true
  def handle_params(%{"slug" => slug}, _uri, socket) do
    case Essays.get_essay(slug) do
      nil ->
        {:noreply,
         socket
         |> put_flash(:error, "That essay could not be found.")
         |> push_navigate(to: ~p"/")}

      essay ->
        {older, newer} = Essays.adjacent_essays(slug)

        {:noreply,
         socket
         |> assign(:essay, essay)
         |> assign(:older_essay, older)
         |> assign(:newer_essay, newer)
         |> assign(:citation, Essay.citation_text(essay))
         |> assign(:page_title, Essay.plain_text(essay.title))
         |> assign(:page_description, Essay.plain_text(essay.abstract || essay.subtitle))
         |> assign(:current_path, "/essays/#{slug}")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <%!-- Reading progress hairline fixed at top of viewport --%>
    <div id="reading-progress" phx-hook="ReadingProgress" class="reading-progress-track">
      <div class="reading-progress-bar"></div>
    </div>

    <Layouts.app flash={@flash} current_path={@current_path} wide={true}>
      <div class="mb-8">
        <.link
          navigate={~p"/"}
          class="inline-flex items-center gap-1.5 text-xs font-mono-meta text-[var(--ink-subtle)] hover:text-[var(--accent)] transition-colors"
        >
          <span aria-hidden="true">&larr;</span> All essays
        </.link>
      </div>

      <div class="lg:grid lg:grid-cols-[minmax(0,1fr)_220px] lg:gap-14 xl:gap-20 items-start">
        <%!-- Main Reading Column --%>
        <article class="min-w-0 max-w-[66ch]">
          <header class="pb-8 mb-8 border-b border-[var(--rule)]">
            <div class="flex flex-wrap items-center gap-x-2.5 gap-y-1.5 text-xs font-mono-meta text-[var(--ink-subtle)] mb-4">
              <time datetime={Date.to_iso8601(@essay.date)}>
                {Essay.formatted_date(@essay)}
              </time>
              <span aria-hidden="true">·</span>
              <span>{@essay.reading_time} min read</span>
              <span aria-hidden="true">·</span>
              <span>{format_number(@essay.word_count)} words</span>
              <%= if @essay.citation_style do %>
                <span aria-hidden="true">·</span>
                <span>{@essay.citation_style}</span>
              <% end %>
              <%= if @essay.draft do %>
                <span class="px-2 py-0.5 rounded text-[10px] uppercase tracking-wider bg-[var(--accent-soft)] text-[var(--accent)] font-medium">
                  Draft
                </span>
              <% end %>
            </div>

            <h1 class="font-editorial text-3xl sm:text-[2.6rem] font-medium leading-[1.15] tracking-tight text-[var(--ink)]">
              {raw(Essay.inline_html(@essay.title))}
            </h1>

            <%= if @essay.subtitle do %>
              <p class="mt-2.5 font-editorial italic text-xl sm:text-[1.35rem] leading-snug text-[var(--ink-muted)]">
                {raw(Essay.inline_html(@essay.subtitle))}
              </p>
            <% end %>

            <%= if Essay.course_label(@essay) || @essay.term do %>
              <p class="mt-4 text-xs text-[var(--ink-subtle)]">
                <%= if Essay.course_label(@essay) do %>
                  <span>Written for {Essay.course_label(@essay)}</span>
                <% end %>
                <%= if @essay.term do %>
                  <span>
                    {if Essay.course_label(@essay), do: " · ", else: ""}{@essay.term}
                  </span>
                <% end %>
              </p>
            <% end %>

            <%= if @essay.tags != [] do %>
              <div class="mt-5 flex flex-wrap gap-2">
                <.link
                  :for={tag <- @essay.tags}
                  navigate={~p"/?topic=#{tag}"}
                  class="text-[11px] font-mono-meta px-2.5 py-0.5 rounded-full bg-[var(--bg-surface)] border border-[var(--rule)] text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--accent)] transition-colors"
                >
                  {tag}
                </.link>
              </div>
            <% end %>

            <%= if @essay.abstract do %>
              <div class="mt-7 p-5 rounded-md bg-[var(--bg-surface)] border border-[var(--rule)]">
                <p class="font-mono-meta text-[10px] tracking-[0.14em] uppercase text-[var(--accent)] mb-2">
                  Abstract
                </p>
                <p class="font-editorial text-[0.98rem] leading-relaxed text-[var(--ink-muted)]">
                  {raw(Essay.inline_html(@essay.abstract))}
                </p>
              </div>
            <% end %>
          </header>

          <%!-- Mobile Collapsible Table of Contents --%>
          <%= if @essay.toc != [] do %>
            <details class="lg:hidden mb-8 rounded-md border border-[var(--rule)] bg-[var(--bg-surface)] px-4 py-3">
              <summary class="cursor-pointer font-mono-meta text-[11px] uppercase tracking-[0.12em] text-[var(--ink-muted)] font-medium select-none">
                Contents ({length(@essay.toc)})
              </summary>
              <nav class="mt-3 pt-2 border-t border-[var(--rule)]" aria-label="Table of contents">
                <ul class="space-y-1.5 text-sm">
                  <li :for={item <- @essay.toc}>
                    <a
                      href={"##{item.id}"}
                      class={[
                        "block py-0.5 text-[var(--ink-muted)] hover:text-[var(--accent)] transition-colors",
                        item.level == 3 && "pl-4 text-[0.82rem] italic"
                      ]}
                    >
                      {item.text}
                    </a>
                  </li>
                </ul>
              </nav>
            </details>
          <% end %>

          <%!-- Essay Prose (with interactive footnotes & Works Cited hanging indents) --%>
          <div
            id={"essay-body-#{@essay.slug}"}
            phx-hook="FootnotePopover"
            class="essay-prose"
          >
            {raw(@essay.body_html)}
          </div>

          <%!-- Cite This Essay Card --%>
          <section
            class="mt-14 pt-6 border-t border-[var(--rule)]"
            aria-label="How to cite this essay"
          >
            <div class="rounded-md border border-[var(--rule)] bg-[var(--bg-surface)] p-5">
              <div class="flex items-center justify-between gap-4 mb-2.5">
                <h2 class="font-mono-meta text-[11px] uppercase tracking-[0.12em] text-[var(--ink-subtle)]">
                  Cite this essay
                </h2>
                <button
                  id={"copy-citation-#{@essay.slug}"}
                  type="button"
                  phx-hook="CopyButton"
                  data-copy-text={@citation}
                  data-default-label="Copy citation"
                  class="cursor-pointer inline-flex items-center gap-1.5 text-xs font-mono-meta px-2.5 py-1 rounded border border-[var(--rule)] bg-[var(--bg-paper)] text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--accent)] transition-colors"
                >
                  <.icon name="hero-clipboard-document" class="size-3.5" />
                  <span data-copy-label>Copy citation</span>
                </button>
              </div>
              <p class="font-editorial text-sm leading-relaxed text-[var(--ink-muted)] select-all">
                {@citation}
              </p>
            </div>
          </section>

          <%!-- Previous / Next Essay Navigation --%>
          <%= if @older_essay || @newer_essay do %>
            <nav
              class="mt-10 pt-8 border-t border-[var(--rule)] grid grid-cols-1 sm:grid-cols-2 gap-6"
              aria-label="Adjacent essays"
            >
              <div>
                <%= if @older_essay do %>
                  <.link navigate={~p"/essays/#{@older_essay.slug}"} class="group block">
                    <span class="font-mono-meta text-[10px] uppercase tracking-[0.12em] text-[var(--ink-subtle)]">
                      &larr; Earlier essay
                    </span>
                    <span class="mt-1 block font-editorial text-base text-[var(--ink)] group-hover:text-[var(--accent)] transition-colors leading-snug">
                      {raw(Essay.inline_html(@older_essay.title))}
                    </span>
                  </.link>
                <% end %>
              </div>

              <div class="sm:text-right">
                <%= if @newer_essay do %>
                  <.link navigate={~p"/essays/#{@newer_essay.slug}"} class="group block">
                    <span class="font-mono-meta text-[10px] uppercase tracking-[0.12em] text-[var(--ink-subtle)]">
                      Later essay &rarr;
                    </span>
                    <span class="mt-1 block font-editorial text-base text-[var(--ink)] group-hover:text-[var(--accent)] transition-colors leading-snug">
                      {raw(Essay.inline_html(@newer_essay.title))}
                    </span>
                  </.link>
                <% end %>
              </div>
            </nav>
          <% end %>
        </article>

        <%!-- Desktop Sticky Table of Contents Sidebar --%>
        <%= if @essay.toc != [] do %>
          <aside class="hidden lg:block sticky top-10 max-h-[calc(100vh-5rem)] overflow-y-auto pr-2">
            <nav
              id={"toc-#{@essay.slug}"}
              phx-hook="TocSpy"
              aria-label="Table of contents"
            >
              <p class="font-mono-meta text-[10px] uppercase tracking-[0.14em] text-[var(--ink-subtle)] mb-3">
                On this page
              </p>
              <ul class="border-l border-[var(--rule)] space-y-1">
                <li :for={item <- @essay.toc}>
                  <a
                    href={"##{item.id}"}
                    data-toc-id={item.id}
                    class={[
                      "block -ml-px border-l border-transparent py-1 text-[0.78rem] leading-snug text-[var(--ink-muted)] hover:text-[var(--accent)] transition-colors",
                      if(item.level == 3, do: "pl-6 italic", else: "pl-3.5")
                    ]}
                  >
                    {item.text}
                  </a>
                </li>
              </ul>

              <%= if @essay.has_footnotes do %>
                <p class="mt-6 text-[11px] leading-relaxed text-[var(--ink-subtle)]">
                  Hover or click any inline note number to preview the citation.
                </p>
              <% end %>
            </nav>
          </aside>
        <% end %>
      </div>
    </Layouts.app>
    """
  end

  defp format_number(n) when is_integer(n) do
    n
    |> Integer.to_string()
    |> String.reverse()
    |> String.replace(~r/(\d{3})(?=\d)/, "\\1,")
    |> String.reverse()
  end
end
