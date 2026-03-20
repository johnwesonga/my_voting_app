defmodule MyVotingApp.ElectionServer do
  use GenServer
  require Logger

  @topic "election:results"

  @candidates [
    %{id: :aria,   name: "Aria Chen",    party: "Progressive Party",   color: "#6366f1"},
    %{id: :marcus, name: "Marcus Webb",  party: "National Alliance",    color: "#f59e0b"},
    %{id: :linh,   name: "Linh Nguyen",  party: "Citizens First",       color: "#10b981"},
  ]

  # --- Client API ---

  def start_link(_), do: GenServer.start_link(__MODULE__, %{}, name: __MODULE__)

  def get_state,             do: GenServer.call(__MODULE__, :get_state)
  def cast_vote(candidate_id), do: GenServer.call(__MODULE__, {:cast_vote, candidate_id})
  def open_poll,             do: GenServer.call(__MODULE__, :open_poll)
  def close_poll,            do: GenServer.call(__MODULE__, :close_poll)
  def reset,                 do: GenServer.call(__MODULE__, :reset)

  # --- Callbacks ---

  def init(_) do
    {:ok, initial_state()}
  end

  def handle_call(:get_state, _from, state) do
    {:reply, public_state(state), state}
  end

  def handle_call({:cast_vote, candidate_id}, _from, %{status: :open} = state) do
    if Map.has_key?(state.votes, candidate_id) do
      new_votes  = Map.update!(state.votes, candidate_id, &(&1 + 1))
      new_total  = state.total_votes + 1
      new_state  = %{state | votes: new_votes, total_votes: new_total}

      broadcast(new_state)
      {:reply, :ok, new_state}
    else
      {:reply, {:error, :invalid_candidate}, state}
    end
  end

  def handle_call({:cast_vote, _}, _from, state) do
    {:reply, {:error, :poll_closed}, state}
  end

  def handle_call(:open_poll, _from, state) do
    new_state = %{state | status: :open}
    broadcast(new_state)
    {:reply, :ok, new_state}
  end

  def handle_call(:close_poll, _from, state) do
    new_state = %{state | status: :closed}
    broadcast(new_state)
    {:reply, :ok, new_state}
  end

  def handle_call(:reset, _from, _state) do
    new_state = initial_state()
    broadcast(new_state)
    {:reply, :ok, new_state}
  end

  # --- Private ---

  defp initial_state do
    votes = @candidates |> Enum.map(& {&1.id, 0}) |> Map.new()
    %{votes: votes, total_votes: 0, status: :open, candidates: @candidates}
  end

  defp public_state(%{votes: votes, total_votes: total, status: status, candidates: candidates}) do
    results =
      candidates
      |> Enum.map(fn c ->
        count = Map.get(votes, c.id, 0)
        pct   = if total > 0, do: Float.round(count / total * 100, 1), else: 0.0
        Map.merge(c, %{votes: count, percentage: pct})
      end)
      |> Enum.sort_by(& &1.votes, :desc)

    winner =
      if status == :closed and total > 0 do
        Enum.max_by(results, & &1.votes)
      end

    %{results: results, total_votes: total, status: status, winner: winner}
  end

  defp broadcast(state) do
    Phoenix.PubSub.broadcast( MyVotingApp.PubSub, @topic, {:election_update, public_state(state)})
  end

end
