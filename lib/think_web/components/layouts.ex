defmodule ThinkWeb.Layouts do
  @moduledoc """
  Shared editorial layouts and navigation components.
  """
  use ThinkWeb, :html

  embed_templates "layouts/*"

  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :current_path, :string, default: "/"
  attr :wide, :boolean, default: false, doc: "uses wider container for TOC + reading layout"

  slot :inner_block, required: true

  def app(assigns) do
    assigns = assign(assigns, :site, Think.Site.all())

    ~H"""
    <div class="min-h-screen flex flex-col bg-[var(--bg-paper)] text-[var(--ink)]">
      <header class="border-b border-[var(--rule)]">
        <div class={[
          "mx-auto px-5 sm:px-8 h-16 flex items-center justify-between gap-4",
          if(@wide, do: "max-w-6xl", else: "max-w-4xl")
        ]}>
          <.link
            navigate={~p"/"}
            class="group flex items-center gap-2.5 text-[var(--ink)] hover:text-[var(--accent)] transition-colors"
          >
            <.brand_mark class="size-7 text-[var(--accent)] shrink-0 transition-transform duration-200 group-hover:scale-105" />
            <span class="flex items-baseline gap-2.5">
              <span class="font-editorial text-xl font-medium tracking-tight">
                {@site.name}
              </span>
              <span class="hidden sm:inline text-xs tracking-wide text-[var(--ink-subtle)]">
                {@site.author}
              </span>
            </span>
          </.link>

          <nav class="flex items-center gap-5 sm:gap-6 text-sm" aria-label="Primary navigation">
            <.link
              navigate={~p"/"}
              class={[
                "transition-colors",
                if(@current_path == "/",
                  do: "text-[var(--accent)] font-medium",
                  else: "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                )
              ]}
            >
              Essays
            </.link>
            <.link
              navigate={~p"/about"}
              class={[
                "transition-colors",
                if(@current_path == "/about",
                  do: "text-[var(--accent)] font-medium",
                  else: "text-[var(--ink-muted)] hover:text-[var(--ink)]"
                )
              ]}
            >
              About
            </.link>
            <.theme_toggle />
          </nav>
        </div>
      </header>

      <main class="flex-1">
        <div class={[
          "mx-auto px-5 sm:px-8 py-10 sm:py-14",
          if(@wide, do: "max-w-6xl", else: "max-w-4xl")
        ]}>
          {render_slot(@inner_block)}
        </div>
      </main>

      <footer class="border-t border-[var(--rule)] mt-16">
        <div class={[
          "mx-auto px-5 sm:px-8 py-8 flex flex-col sm:flex-row sm:items-center justify-between gap-4 text-xs text-[var(--ink-subtle)]",
          if(@wide, do: "max-w-6xl", else: "max-w-4xl")
        ]}>
          <div>
            <span class="font-editorial text-sm text-[var(--ink-muted)]">{@site.name}</span>
            <span class="mx-2">·</span>
            <span>© {Date.utc_today().year} {@site.copyright_holder}</span>
          </div>
          <div class="flex items-center gap-4">
            <span>{@site.program}</span>
            <span aria-hidden="true" class="text-[var(--rule)]">|</span>
            <span>Built with Phoenix &amp; LiveView</span>
          </div>
        </div>
      </footer>

      <.flash_group flash={@flash} />
    </div>
    """
  end

  attr :flash, :map, required: true
  attr :id, :string, default: "flash-group"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("Connection lost")}
        phx-disconnected={
          show(".phx-client-error #client-error")
          |> JS.remove_attribute("hidden", to: ".phx-client-error #client-error")
        }
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong")}
        phx-disconnected={
          show(".phx-server-error #server-error")
          |> JS.remove_attribute("hidden", to: ".phx-server-error #server-error")
        }
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Editorial brand mark: open book rising into a pointed arch with a subtle cross-star.
  Inherits color via `currentColor` so it adapts cleanly to light and dark themes.
  """
  attr :class, :string, default: "size-7"

  def brand_mark(assigns) do
    ~H"""
    <svg
      xmlns="http://www.w3.org/2000/svg"
      viewBox="0 0 64 64"
      fill="none"
      class={@class}
      aria-hidden="true"
    >
      <path
        d="M15 30 C15 17.5 22.5 11.5 32 6 C41.5 11.5 49 17.5 49 30"
        stroke="currentColor"
        stroke-width="3.2"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
      <path
        d="M15 30 H9 V51 H25.5 Q29.5 51 32 54 Q34.5 51 38.5 51 H55 V30 H49"
        stroke="currentColor"
        stroke-width="3.2"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
      <path
        d="M15 30 Q24.5 30 32 37.5 Q39.5 30 49 30 V46.5 Q39.5 46.5 32 52.5 Q24.5 46.5 15 46.5 Z"
        stroke="currentColor"
        stroke-width="3.2"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
      <path d="M32 37.5 V52.5" stroke="currentColor" stroke-width="3.2" stroke-linecap="round" />
      <path
        d="M32 12 L33.6 18.6 L40.4 20 L33.6 21.4 L32 31 L30.4 21.4 L23.6 20 L30.4 18.6 Z"
        fill="currentColor"
      />
      <path
        d="M27.4 15.4 L29.2 17.2 M36.6 15.4 L34.8 17.2 M27.4 24.6 L29.2 22.8 M36.6 24.6 L34.8 22.8"
        stroke="currentColor"
        stroke-width="1.6"
        stroke-linecap="round"
      />
    </svg>
    """
  end

  @doc """
  Subtle editorial light / dark reading mode toggle.
  """
  def theme_toggle(assigns) do
    ~H"""
    <div
      class="inline-flex items-center rounded-full border border-[var(--rule)] bg-[var(--bg-surface)] p-0.5"
      role="group"
      aria-label="Reading theme"
    >
      <button
        type="button"
        title="Light reading mode"
        aria-label="Light reading mode"
        class="flex items-center justify-center rounded-full p-1.5 cursor-pointer text-[var(--ink-subtle)] hover:text-[var(--ink)] [[data-theme=light]_&]:bg-[var(--bg-paper)] [[data-theme=light]_&]:text-[var(--accent)] [[data-theme=light]_&]:shadow-xs transition-colors"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
      >
        <.icon name="hero-sun-micro" class="size-3.5" />
      </button>

      <button
        type="button"
        title="Dark reading mode"
        aria-label="Dark reading mode"
        class="flex items-center justify-center rounded-full p-1.5 cursor-pointer text-[var(--ink-subtle)] hover:text-[var(--ink)] [[data-theme=dark]_&]:bg-[var(--bg-paper)] [[data-theme=dark]_&]:text-[var(--accent)] [[data-theme=dark]_&]:shadow-xs transition-colors"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
      >
        <.icon name="hero-moon-micro" class="size-3.5" />
      </button>
    </div>
    """
  end
end
