defmodule ThinkWeb.HomeLive do
  use ThinkWeb, :live_view

  alias Think.Essays
  alias Think.Essays.Essay
  alias Think.Site

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, nil)
     |> assign(:site, Site.all())
     |> assign(:current_path, "/")}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    active_topic =
      params
      |> Map.get("topic")
      |> normalize_param()

    all_essays = Essays.list_essays()
    facets = Essays.facets(all_essays)
    stats = Essays.stats(all_essays)

    filtered_essays =
      case active_topic do
        nil -> all_essays
        topic -> Essays.list_essays(tag: topic)
      end

    {:noreply,
     socket
     |> assign(:active_topic, active_topic)
     |> assign(:essays, filtered_essays)
     |> assign(:topics, facets.tags)
     |> assign(:stats, stats)}
  end

  @impl true
  def handle_event("filter_topic", %{"topic" => topic}, socket) do
    target =
      case normalize_param(topic) do
        nil -> ~p"/"
        t -> if t == socket.assigns.active_topic, do: ~p"/", else: ~p"/?topic=#{t}"
      end

    {:noreply, push_patch(socket, to: target)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_path={@current_path}>
      <%!-- Editorial Masthead --%>
      <section class="pb-10 border-b border-[var(--rule)]">
        <p class="font-mono-meta text-[11px] tracking-[0.14em] uppercase text-[var(--accent)] mb-3">
          {@site.program}
        </p>
        <h1 class="font-editorial text-4xl sm:text-5xl font-medium tracking-tight leading-[1.12] text-[var(--ink)]">
          {@site.name}
        </h1>
        <p class="mt-4 font-editorial text-lg sm:text-xl text-[var(--ink-muted)] max-w-2xl leading-relaxed">
          {@site.tagline}
        </p>
        <div class="mt-6 flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-[var(--ink-subtle)] font-mono-meta">
          <span>
            {@stats.essay_count} {if @stats.essay_count == 1, do: "essay", else: "essays"}
          </span>
          <span aria-hidden="true">·</span>
          <span>
            {length(@topics)} {if length(@topics) == 1, do: "topic", else: "topics"}
          </span>
          <%= if @stats.essay_count > 0 do %>
            <span aria-hidden="true">·</span>
            <span>~{@stats.avg_reading_time} min avg read</span>
          <% end %>
        </div>
      </section>

      <%!-- Topic Filter Bar --%>
      <%= if @topics != [] do %>
        <section class="py-6 border-b border-[var(--rule)]" aria-label="Filter essays by topic">
          <div class="flex flex-wrap items-center gap-2">
            <span class="text-[11px] font-mono-meta uppercase tracking-[0.1em] text-[var(--ink-subtle)] mr-1.5">
              Topics
            </span>

            <button
              type="button"
              phx-click="filter_topic"
              phx-value-topic=""
              class={[
                "cursor-pointer px-3 py-1 rounded-full text-xs border transition-colors",
                if(is_nil(@active_topic),
                  do: "bg-[var(--accent)] text-[var(--bg-paper)] border-[var(--accent)] font-medium",
                  else:
                    "bg-transparent text-[var(--ink-muted)] border-[var(--rule)] hover:border-[var(--ink-subtle)] hover:text-[var(--ink)]"
                )
              ]}
            >
              All <span class="ml-1 opacity-75">{@stats.essay_count}</span>
            </button>

            <button
              :for={topic <- @topics}
              type="button"
              phx-click="filter_topic"
              phx-value-topic={topic.value}
              aria-pressed={@active_topic == topic.value}
              class={[
                "cursor-pointer px-3 py-1 rounded-full text-xs border transition-colors capitalize",
                if(@active_topic == topic.value,
                  do: "bg-[var(--accent)] text-[var(--bg-paper)] border-[var(--accent)] font-medium",
                  else:
                    "bg-transparent text-[var(--ink-muted)] border-[var(--rule)] hover:border-[var(--ink-subtle)] hover:text-[var(--ink)]"
                )
              ]}
            >
              {topic.value} <span class="ml-1 opacity-70">{topic.count}</span>
            </button>
          </div>
        </section>
      <% end %>

      <%!-- Essay Index --%>
      <section class="mt-2" aria-label="Essays">
        <%= if @essays == [] do %>
          <div class="py-16 text-center">
            <p class="font-editorial text-xl text-[var(--ink-muted)]">
              <%= if @active_topic do %>
                No essays found under “{@active_topic}”.
              <% else %>
                No essays published yet.
              <% end %>
            </p>
            <%= if @active_topic do %>
              <button
                type="button"
                phx-click="filter_topic"
                phx-value-topic=""
                class="mt-4 cursor-pointer text-sm text-[var(--accent)] underline underline-offset-4 hover:text-[var(--accent-hover)]"
              >
                Show all essays
              </button>
            <% else %>
              <p class="mt-2 text-sm text-[var(--ink-subtle)]">
                Import a Word document with
                <code class="font-mono-meta text-xs bg-[var(--bg-surface)] px-1.5 py-0.5 rounded border border-[var(--rule)]">
                  ./scripts/import-docx.sh
                </code>
                to add your first essay.
              </p>
            <% end %>
          </div>
        <% else %>
          <ol class="divide-y divide-[var(--rule)]">
            <li :for={essay <- @essays} class="py-9 group">
              <article>
                <div class="flex flex-wrap items-center gap-x-2.5 gap-y-1 text-xs font-mono-meta text-[var(--ink-subtle)] mb-2.5">
                  <time datetime={Date.to_iso8601(essay.date)}>
                    {Essay.formatted_date(essay)}
                  </time>
                  <span aria-hidden="true">·</span>
                  <span>{essay.reading_time} min read</span>
                  <%= if Essay.course_label(essay) do %>
                    <span aria-hidden="true">·</span>
                    <span class="text-[var(--ink-muted)]">{Essay.course_label(essay)}</span>
                  <% end %>
                  <%= if essay.draft do %>
                    <span class="ml-1 px-2 py-0.5 rounded text-[10px] uppercase tracking-wider bg-[var(--accent-soft)] text-[var(--accent)] font-medium">
                      Draft
                    </span>
                  <% end %>
                </div>

                <h2 class="font-editorial text-2xl sm:text-[1.75rem] font-medium leading-snug tracking-tight">
                  <.link
                    navigate={~p"/essays/#{essay.slug}"}
                    class="text-[var(--ink)] group-hover:text-[var(--accent)] transition-colors"
                  >
                    {raw(Essay.inline_html(essay.title))}
                  </.link>
                </h2>

                <%= if essay.subtitle do %>
                  <p class="mt-1 font-editorial italic text-base sm:text-lg text-[var(--ink-muted)] leading-snug">
                    {raw(Essay.inline_html(essay.subtitle))}
                  </p>
                <% end %>

                <%= if essay.abstract do %>
                  <p class="mt-3.5 text-[0.95rem] leading-relaxed text-[var(--ink-muted)] max-w-2xl">
                    {raw(Essay.inline_html(essay.abstract))}
                  </p>
                <% end %>

                <div class="mt-4 flex flex-wrap items-center justify-between gap-3">
                  <div class="flex flex-wrap items-center gap-2">
                    <button
                      :for={tag <- essay.tags}
                      type="button"
                      phx-click="filter_topic"
                      phx-value-topic={tag}
                      class={[
                        "cursor-pointer text-[11px] font-mono-meta px-2 py-0.5 rounded border transition-colors",
                        if(@active_topic == tag,
                          do: "bg-[var(--accent-soft)] border-[var(--accent)] text-[var(--accent)]",
                          else:
                            "bg-[var(--bg-surface)] border-[var(--rule)] text-[var(--ink-muted)] hover:border-[var(--accent)] hover:text-[var(--accent)]"
                        )
                      ]}
                    >
                      {tag}
                    </button>
                  </div>

                  <.link
                    navigate={~p"/essays/#{essay.slug}"}
                    class="inline-flex items-center gap-1 text-xs font-medium text-[var(--accent)] hover:text-[var(--accent-hover)] transition-colors"
                  >
                    Read essay <span aria-hidden="true">&rarr;</span>
                  </.link>
                </div>
              </article>
            </li>
          </ol>
        <% end %>
      </section>
    </Layouts.app>
    """
  end

  defp normalize_param(nil), do: nil

  defp normalize_param(val) when is_binary(val) do
    case val |> String.trim() |> String.downcase() do
      "" -> nil
      clean -> clean
    end
  end
end
