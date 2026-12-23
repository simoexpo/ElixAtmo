defmodule ElixAtmoTest do
  use ExUnit.Case, async: false

  alias ElixAtmo.Model.UserData
  alias ElixAtmo.Model.AppData
  alias ElixAtmo.Model.Token

  @user_data %UserData{email: "simoexpo@email.com", password: "password"}
  @app_data %AppData{app_id: "id", client_secret: "secret"}
  @scopes ["scope_1", "scope_2"]

  @token %Token{
    access_token: "access_token",
    expires_in: 1000,
    refresh_token: "refresh_token",
    scope: @scopes
  }
  @token_json Jason.encode!(%{
                "access_token" => "access_token",
                "expires_in" => 1000,
                "refresh_token" => "refresh_token",
                "scope" => @scopes
              })

  # A fake Netatmo: the library is pointed at it through the :host setting.
  setup do
    bypass = Bypass.open()
    Application.put_env(:elixatmo, :host, "http://localhost:#{bypass.port}")
    on_exit(fn -> Application.delete_env(:elixatmo, :host) end)
    {:ok, bypass: bypass}
  end

  test "get_access_token should retrieve an access token", %{bypass: bypass} do
    Bypass.expect_once(bypass, "POST", "/oauth2/token", &Plug.Conn.resp(&1, 200, @token_json))

    assert {:ok, @token} == ElixAtmo.get_access_token(@user_data, @app_data, @scopes)
  end

  test "get_access_token should return :error if netatmo replies with an error", %{bypass: bypass} do
    Bypass.expect_once(bypass, "POST", "/oauth2/token", &Plug.Conn.resp(&1, 400, ""))

    assert :error == ElixAtmo.get_access_token(@user_data, @app_data, @scopes)
  end

  test "refresh_access_token should refresh the access token", %{bypass: bypass} do
    Bypass.expect_once(bypass, "POST", "/oauth2/token", &Plug.Conn.resp(&1, 200, @token_json))

    assert {:ok, @token} == ElixAtmo.refresh_access_token("refresh_token", @app_data)
  end

  test "refresh_access_token should return :error if netatmo replies with an error", %{
    bypass: bypass
  } do
    Bypass.expect_once(bypass, "POST", "/oauth2/token", &Plug.Conn.resp(&1, 400, ""))

    assert :error == ElixAtmo.refresh_access_token("refresh_token", @app_data)
  end

  test "get_stations_data should retrieve data from the weather station", %{bypass: bypass} do
    expected_stations_data = %{
      "body" => %{
        "devices" => [
          %{
            "_id" => "XX:XX:XX:XX:XX:XX",
            "cipher_id" => "cipher_id",
            "date_setup" => 1_514_559_334,
            "last_setup" => 1_514_559_334,
            "type" => "NAMain",
            "last_status_store" => 1_529_619_234,
            "module_name" => "module_name",
            "firmware" => 135,
            "last_upgrade" => 1_514_559_337,
            "wifi_status" => 22,
            "co2_calibrating" => false,
            "station_name" => "station_name",
            "data_type" => [
              "Temperature",
              "CO2",
              "Humidity",
              "Noise",
              "Pressure"
            ],
            "place" => %{
              "altitude" => 833,
              "city" => "city",
              "country" => "IT",
              "timezone" => "Europe/Rome",
              "location" => [
                9.1900328466799,
                45.464199306884
              ]
            },
            "dashboard_data" => %{
              "time_utc" => 1_529_619_215,
              "Temperature" => 24.1,
              "CO2" => 561,
              "Humidity" => 58,
              "Noise" => 35,
              "Pressure" => 1023.3,
              "AbsolutePressure" => 926.2,
              "min_temp" => 24.1,
              "max_temp" => 24.2,
              "date_min_temp" => 1_529_619_215,
              "date_max_temp" => 1_529_618_612,
              "temp_trend" => "stable",
              "pressure_trend" => "down"
            },
            "modules" => [
              %{
                "_id" => "XX:XX:XX:XX:XX:XX",
                "type" => "NAModule1",
                "module_name" => "module_name",
                "data_type" => [
                  "Temperature",
                  "Humidity"
                ],
                "last_setup" => 1_514_559_418,
                "dashboard_data" => %{
                  "time_utc" => 1_529_619_188,
                  "Temperature" => 15.7,
                  "Humidity" => 75,
                  "min_temp" => 15.7,
                  "max_temp" => 16,
                  "date_min_temp" => 1_529_619_188,
                  "date_max_temp" => 1_529_618_573,
                  "temp_trend" => "down"
                },
                "firmware" => 46,
                "last_message" => 1_529_619_227,
                "last_seen" => 1_529_619_188,
                "rf_status" => 79,
                "battery_vp" => 5648,
                "battery_percent" => 85
              }
            ]
          }
        ],
        "user" => %{
          "mail" => "user@mail.com",
          "administrative" => %{
            "lang" => "it-IT",
            "reg_locale" => "it-IT",
            "country" => "IT_IT",
            "unit" => 0,
            "windunit" => 0,
            "pressureunit" => 0,
            "feel_like_algo" => 0
          }
        }
      },
      "status" => "ok",
      "time_exec" => 0.064925909042358,
      "time_server" => 1_529_619_830
    }

    Bypass.expect_once(bypass, "GET", "/api/getstationsdata", fn conn ->
      assert conn.query_string == "access_token=access_token"
      Plug.Conn.resp(conn, 200, Jason.encode!(expected_stations_data))
    end)

    assert {:ok, expected_stations_data} == ElixAtmo.get_stations_data("access_token")
  end

  test "get_stations_data should return :error if netatmo replies with an error", %{
    bypass: bypass
  } do
    Bypass.expect_once(bypass, "GET", "/api/getstationsdata", &Plug.Conn.resp(&1, 500, ""))

    assert :error == ElixAtmo.get_stations_data("access_token")
  end
end
