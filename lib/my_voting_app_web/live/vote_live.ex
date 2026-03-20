defmodule MyVotingAppWeb.VoteLive do
  use MyVotingAppWeb, :live_view
  @topic "election:results"


  def mount(_params, _session, socket) do
    if connected?(socket) do
      Phoenix.PubSub.subscribe(MyVotingApp.PubSub, @topic)
    end

  state = MyVotingApp.ElectionServer.get_state()
    {:ok, assign(socket, state) |> assign(voted_for: nil, flash_msg: nil)}
  end

  def handle_event("vote", %{"candidate" => candidate}, %{assigns: %{voted_for: nil, status: :open}} = socket) do
    candidate_id = String.to_existing_atom(candidate)

    case MyVotingApp.ElectionServer.cast_vote(candidate_id) do
      :ok ->
        {:noreply, assign(socket, voted_for: candidate_id, flash_msg: "Vote cast!")}
      {:error, :poll_closed} ->
        {:noreply, assign(socket, flash_msg: "Poll is closed.")}
      _ ->
        {:noreply, assign(socket, flash_msg: "Something went wrong.")}
    end
  end

  def handle_event("vote", _params, socket) do
    msg = if socket.assigns.voted_for, do: "You have already voted.", else: "Poll is closed."
    {:noreply, assign(socket, flash_msg: msg)}
  end

  def handle_info({:election_update, state}, socket) do
    {:noreply, assign(socket, state)}
  end

  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-950 text-white p-8">
      <div class="max-w-2xl mx-auto">

        <%!-- Header --%>
        <div class="mb-8 text-center">
          <h1 class="text-3xl font-semibold tracking-tight">General Election 2024</h1>
          <p class="text-gray-400 mt-1">
            <%= @total_votes %> votes cast ·
            <span class={if @status == :open, do: "text-green-400", else: "text-red-400"}>
              Poll <%= if @status == :open, do: "open", else: "closed" %>
            </span>
          </p>
        </div>

        <%!-- Winner banner --%>
        <%= if @winner do %>
          <div class="mb-6 rounded-xl p-5 text-center" style={"background: #{@winner.color}22; border: 1px solid #{@winner.color}55"}>
            <p class="text-sm uppercase tracking-widest text-gray-300 mb-1">Winner</p>
            <p class="text-2xl font-semibold"><%= @winner.name %></p>
            <p class="text-gray-300"><%= @winner.party %> · <%= @winner.percentage %>%</p>
          </div>
        <% end %>

        <%!-- Flash --%>
        <%= if @flash_msg do %>
          <div class="mb-4 text-center text-sm text-yellow-300"><%= @flash_msg %></div>
        <% end %>

        <%!-- Candidates --%>
        <div class="space-y-4">
          <%= for c <- @results do %>
            <button
              phx-click="vote"
              phx-value-candidate={c.id}
              class={[
                "w-full text-left rounded-xl p-5 border transition-all",
                "hover:brightness-110 active:scale-[0.99]",
                if(@voted_for == c.id,
                  do: "border-white/40 ring-2 ring-white/20",
                  else: "border-white/10")
              ]}
              style={"background: #{c.color}18; border-color: #{c.color}44"}
            >
              <div class="flex justify-between items-start mb-3">
                <div>
                  <p class="font-semibold text-lg"><%= c.name %></p>
                  <p class="text-sm text-gray-400"><%= c.party %></p>
                </div>
                <div class="text-right">
                  <p class="text-2xl font-bold" style={"color: #{c.color}"}><%= c.percentage %>%</p>
                  <p class="text-sm text-gray-400"><%= c.votes %> votes</p>
                </div>
              </div>

              <%!-- Bar chart --%>
              <div class="w-full bg-white/5 rounded-full h-2">
                <div
                  class="h-2 rounded-full transition-all duration-500"
                  style={"width: #{c.percentage}%; background: #{c.color}"}
                />
              </div>
            </button>
          <% end %>
        </div>

        <p class="text-center text-xs text-gray-600 mt-8">
          Results update live · <%= if @voted_for, do: "You voted · ", else: "" %>click a candidate to vote
        </p>
      </div>
    </div>
    """
  end

end
