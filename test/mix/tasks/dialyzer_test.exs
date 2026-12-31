defmodule Mix.Tasks.DialyzerTest do
  use ExUnit.Case

  import ExUnit.CaptureIO, only: [capture_io: 1]

  defp in_project(app, f) when is_atom(app) do
    Mix.Project.in_project(app, "test/fixtures/#{Atom.to_string(app)}", fn _ -> f.() end)
  end

  defp no_delete_plt(plt, _, _, _), do: IO.puts("About to delete PLT file: #{plt}")

  test "Delete PLT file name" do
    in_project(:local_plt, fn ->
      fun = fn -> Mix.Tasks.Dialyzer.clean([], &no_delete_plt/4) end

      assert Regex.match?(
               ~r/About to delete PLT file: .*\/test\/fixtures\/local_plt\/local.plt/,
               capture_io(fun)
             )
    end)
  end

  test "the incremental PLT is deleted too" do
    in_project(:local_plt, fn ->
      fun = fn -> Mix.Tasks.Dialyzer.clean([], &no_delete_plt/4) end

      assert capture_io(fun) =~
               ~r/About to delete PLT file: .*\/test\/fixtures\/local_plt\/local.plt.incremental/
    end)
  end

  test "Core PLTs are not deleted without --all flag" do
    in_project(:local_plt, fn ->
      fun = fn -> Mix.Tasks.Dialyzer.clean([], &no_delete_plt/4) end

      assert not Regex.match?(
               ~r/About to delete PLT file: .*dialyxir_erlang/,
               capture_io(fun)
             )
    end)
  end

  test "Core PLTs are deleted with --all flag" do
    in_project(:local_plt, fn ->
      fun = fn -> Mix.Tasks.Dialyzer.clean([{:all, true}], &no_delete_plt/4) end

      assert Regex.match?(
               ~r/About to delete PLT file: .*dialyxir_erlang/,
               capture_io(fun)
             )
    end)
  end

  test "Does not crash when running on project without mix.lock" do
    in_project(:no_lockfile, fn ->
      fun = fn -> Mix.Tasks.Dialyzer.clean([], &no_delete_plt/4) end
      capture_io(fun)
      # does not assert anything, we just need to ensure this doesn't crash.
    end)
  end

  @tag :output_tests
  test "Informational output is suppressed with --quiet" do
    args = ["dialyzer", "--quiet"]
    env = [{"MIX_ENV", "prod"}]
    {result, 0} = System.cmd("mix", args, env: env)
    assert result == ""
  end

  @tag :output_tests
  test "Only final result is printed with --quiet-with-result" do
    args = ["dialyzer", "--quiet-with-result"]
    env = [{"MIX_ENV", "prod"}]
    {result, 0} = System.cmd("mix", args, env: env)

    assert result =~
             ~r/Total errors: ., Skipped: ., Unnecessary Skips: .\ndone \(passed successfully\)\n/
  end

  @tag :output_tests
  test "Warning is printed when unknown format is requested" do
    args = ["dialyzer", "--format", "foo"]
    env = [{"MIX_ENV", "prod"}]
    {result, 0} = System.cmd("mix", args, env: env)

    assert result =~
             "Unrecognized formatter foo received. Known formatters are dialyzer, dialyxir, github, ignore_file, ignore_file_strict, raw, and short. Falling back to dialyxir."
  end

  test "task runs when custom ignore file provided and exists" do
    in_project(:ignore, fn ->
      fun = fn -> Mix.Tasks.Dialyzer.run(["--ignore-exit-status"]) end

      assert capture_io(fun) =~ "ignore_warnings: ignore_test.exs"
    end)
  end

  test "task runs when custom ignore file provided and does not exist" do
    in_project(:ignore_custom_missing, fn ->
      fun = fn -> Mix.Tasks.Dialyzer.run(["--ignore-exit-status"]) end

      assert capture_io(fun) =~
               ":ignore_warnings opt specified in mix.exs: ignore_test.exs, but file does not exist"
    end)
  end

  test "task runs when custom ignore file provided and it is empty" do
    in_project(:ignore_custom_empty, fn ->
      fun = fn -> Mix.Tasks.Dialyzer.run(["--ignore-exit-status"]) end

      assert capture_io(fun) =~
               ":ignore_warnings opt specified in mix.exs: ignore_test.exs, but file is empty"
    end)
  end

  test "incremental mode skips PLT checking" do
    otp_major = :erlang.system_info(:otp_release) |> List.to_string() |> String.to_integer()

    if otp_major >= 27 do
      in_project(:default_apps, fn ->
        fun = fn -> Mix.Tasks.Dialyzer.run(["--ignore-exit-status", "--no-compile", "--plt"]) end
        output = capture_io(fun)

        refute output =~ "Finding suitable PLTs"
        refute output =~ "Checking PLT"
      end)
    end
  end

  test "--no-incremental flag disables incremental mode" do
    otp_major = :erlang.system_info(:otp_release) |> List.to_string() |> String.to_integer()

    if otp_major >= 27 do
      in_project(:default_apps, fn ->
        fun = fn ->
          Mix.Tasks.Dialyzer.run([
            "--no-incremental",
            "--ignore-exit-status",
            "--no-compile",
            "--plt"
          ])
        end

        output = capture_io(fun)

        assert output =~ "Finding suitable PLTs"
      end)
    end
  end

  test "incremental mode warns that PLT-management options are ignored" do
    in_project(:default_apps, fn ->
      fun = fn ->
        Mix.Tasks.Dialyzer.run([
          "--incremental",
          "--plt",
          "--force-check",
          "--no-compile"
        ])
      end

      output = capture_io(fun)

      assert output =~ "no effect in incremental mode"
      assert output =~ "--plt"
      assert output =~ "--force-check"
    end)
  end

  test "classic mode does not warn about PLT-management options" do
    in_project(:default_apps, fn ->
      fun = fn ->
        Mix.Tasks.Dialyzer.run([
          "--no-incremental",
          "--force-check",
          "--no-compile",
          "--plt"
        ])
      end

      output = capture_io(fun)

      refute output =~ "no effect in incremental mode"
    end)
  end

  describe "parse_warning_apps/1" do
    test "returns nil when the flag is absent" do
      assert Mix.Tasks.Dialyzer.parse_warning_apps(nil) == nil
    end

    test "splits a comma-separated list into app atoms" do
      assert Mix.Tasks.Dialyzer.parse_warning_apps("my_app,my_app_web") ==
               [:my_app, :my_app_web]
    end

    test "trims whitespace and drops empty entries" do
      assert Mix.Tasks.Dialyzer.parse_warning_apps(" my_app , my_app_web ,,") ==
               [:my_app, :my_app_web]
    end
  end
end
