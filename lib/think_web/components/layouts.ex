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
            class="group flex items-baseline gap-2.5 text-[var(--ink)] hover:text-[var(--accent)] transition-colors"
          >
            <span class="font-editorial text-xl font-medium tracking-tight">
              {@site.name}
            </span>
            <span class="hidden sm:inline text-xs tracking-wide text-[var(--ink-subtle)]">
              {@site.author}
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
