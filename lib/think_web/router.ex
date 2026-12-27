defmodule ThinkWeb.Router do
  use ThinkWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {ThinkWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", ThinkWeb do
    pipe_through :api

    get "/health", HealthController, :index
  end

  scope "/", ThinkWeb do
    pipe_through :browser

    live "/", HomeLive, :index
    live "/essays/:slug", EssayLive, :show
    live "/about", AboutLive, :index
  end
end
