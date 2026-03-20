defmodule MyVotingAppWeb.AdminLive do
  use MyVotingAppWeb, :live_view
  alias MyVotingApp.ElectionServer
  @topic "election:results"

  def mount(_params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(MyVotingApp.PubSub, @topic)
    state = ElectionServer.get_state()
    {:ok, assign(socket, state)}
  end

  def handle_event("open",  _, socket), do: action(socket, &MyVotingApp.ElectionServer.open_poll/0)
  def handle_event("close", _, socket), do: action(socket, &MyVotingApp.ElectionServer.close_poll/0)
  def handle_event("reset", _, socket), do: action(socket, &MyVotingApp.ElectionServer.reset/0)

  def handle_info({:election_update, state}, socket), do: {:noreply, assign(socket, state)}

  defp action(socket, fun) do
    fun.()
    {:noreply, socket}
  end

  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-950 text-white p-8">
      <div class="max-w-md mx-auto">
        <h1 class="text-2xl font-semibold mb-2">Admin Panel</h1>
        <p class="text-gray-400 mb-8">
          Status:
          <span class={if @status == :open, do: "text-green-400 font-medium", else: "text-red-400 font-medium"}>
            <%= @status %>
          </span>
          · <%= @total_votes %> votes cast
        </p>

        <div class="space-y-3">
          <button phx-click="open"
            class="w-full py-3 rounded-lg bg-green-600 hover:bg-green-500 font-medium transition-colors">
            Open poll
          </button>
          <button phx-click="close"
            class="w-full py-3 rounded-lg bg-red-600 hover:bg-red-500 font-medium transition-colors">
            Close poll
          </button>
          <button phx-click="reset"
            class="w-full py-3 rounded-lg bg-gray-700 hover:bg-gray-600 font-medium transition-colors">
            Reset all votes
          </button>
        </div>

        <div class="mt-10 space-y-3">
          <%= for c <- @results do %>
            <div class="flex justify-between text-sm py-2 border-b border-white/10">
              <span><%= c.name %></span>
              <span class="text-gray-300"><%= c.votes %> votes · <%= c.percentage %>%</span>
            </div>
          <% end %>
        </div>
      </div>
    </div>
    """
  end

end
