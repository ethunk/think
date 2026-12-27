defmodule ThinkWeb.HealthController do
  use ThinkWeb, :controller

  def index(conn, _params) do
    json(conn, %{status: "ok", app: "think"})
  end
end
