defmodule ElixAtmo.Dal.Endpoints do
  @host "https://api.netatmo.com"
  @token_endpoint "/oauth2/token"
  @get_weather_data_endpoint "/api/getstationsdata"

  # The host can be overridden with `config :elixatmo, host: "..."`, e.g. to point at a fake server in tests.
  def host, do: Application.get_env(:elixatmo, :host, @host)
  def token, do: "#{host()}#{@token_endpoint}"

  # Netatmo tokens contain "|", which is not allowed unescaped in a URL: the query must be encoded.
  def get_stations_data(access_token, nil),
    do: "#{host()}#{@get_weather_data_endpoint}?#{URI.encode_query(access_token: access_token)}"

  def get_stations_data(access_token, device_id),
    do:
      "#{host()}#{@get_weather_data_endpoint}?#{URI.encode_query(access_token: access_token, device_id: device_id)}"
end
