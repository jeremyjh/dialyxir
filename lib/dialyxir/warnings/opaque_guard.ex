defmodule Dialyxir.Warnings.OpaqueGuard do
  @behaviour Dialyxir.Warning

  @impl Dialyxir.Warning
  @spec warning() :: :opaque_guard
  def warning(), do: :opaque_guard

  @impl Dialyxir.Warning
  @spec format_short([String.t()]) :: String.t()
  def format_short([guard | _]) do
    "The guard test #{guard} breaks the opaqueness of its argument."
  end

  @impl Dialyxir.Warning
  @spec format_long([String.t()]) :: String.t()
  def format_long([guard, args]) do
    "The guard test #{guard}#{args} breaks the opaqueness of its argument."
  end

  def format_long([arg1, infix, arg2, arg_positions]) do
    pretty_arg1 = Erlex.pretty_print(arg1)
    pretty_infix = Erlex.pretty_print_infix(infix)
    pretty_arg2 = Erlex.pretty_print(arg2)

    """
    The guard test:

    #{pretty_arg1} #{pretty_infix} #{pretty_arg2}

    breaks the opaqueness of its #{form_positions(arg_positions)}.
    """
  end

  defp form_positions(arg_positions = [_]) do
    "#{Dialyxir.WarningHelpers.form_position_string(arg_positions)} argument"
  end

  defp form_positions(arg_positions) do
    "#{Dialyxir.WarningHelpers.form_position_string(arg_positions)} arguments"
  end

  @impl Dialyxir.Warning
  @spec explain() :: String.t()
  def explain() do
    Dialyxir.Warning.default_explain()
  end
end
