defmodule NixPreviewWeb.PageController do
  use NixPreviewWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
