defmodule NixPreview.Nix do
  @behaviour :gen_statem

  defstruct [:user, :repo, :hash, :output, :nix_build_port, :nix_result_path]

  @impl true
  def callback_mode() do
    :state_functions
  end

  def start_link(opts) do
    user = Keyword.fetch!(opts, :user)
    repo = Keyword.fetch!(opts, :repo)
    hash = Keyword.fetch!(opts, :hash)
    output = Keyword.fetch!(opts, :output)

    :gen_statem.start_link(__MODULE__, {user, repo, hash, output}, [])
  end

  def init({user, repo, hash, output}) do
    port =
      Port.open(
        # TODO Fix nix path
        {:spawn_executable, "/run/current-system/sw/bin/nix"},
        [
          :binary,
          {:args,
           [
             "build",
             "git+ssh://git@github.com/#{user}/#{repo}?rev=#{hash}##{output}",
             "--json",
             "--no-link"
           ]},
          :stderr_to_stdout
        ]
      )

    data = %__MODULE__{user: user, repo: repo, hash: hash, output: output, nix_build_port: port}

    {:ok, :building, data}
  end

  def building(:info, {port, {:data, output}} = msg, %{nix_build_port: port} = data) do
    case JSON.decode(output) do
      [%{"outputs" => %{"out" => nix_result_path}}] ->
        date = %{data | nix_result_path: nix_result_path}
        {:next_event, :loading_docker_image, data}

      output ->
        dbg(output)
        raise "fail: #{output}"
    end
  end

  def build_github(user, repo, hash, output) do
    # nix(
    #   build(
    #     "git+ssh://git@github.com/leaf-insurance/leaf-elixir?rev=7bb00c3b29f9011f9616109d02154df54d124e6f#leaf-elixir"
    #   )
    # )

    port =
      Port.open(
        {:spawn_executable, "/run/current-system/sw/bin/nix"},
        [
          :binary,
          {:args,
           [
             "build",
             "git+ssh://git@github.com/#{user}/#{repo}?rev=#{hash}##{output}",
             "--json",
             "--no-link"
           ]},
          :stderr_to_stdout
        ]
      )
  end
end
