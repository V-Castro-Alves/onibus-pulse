# frozen_string_literal: true

require "faraday"
require "json"

module OnibusPulse
  class UpstreamError < StandardError; end

  class Client
    BASE_URL = "https://onibus.info"
    API_URL = "#{BASE_URL}/api"
    DEFAULT_USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 " \
                         "(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

    def initialize(
      http_client: nil,
      cookie_refresher: nil,
      open_timeout: 5,
      read_timeout: 10,
      user_agent: DEFAULT_USER_AGENT
    )
      @http_client = http_client || default_http_client(open_timeout:, read_timeout:)
      @cookie_refresher = cookie_refresher || method(:refresh_cookies_with_browser)
      @user_agent = user_agent
      @cookie_mutex = Mutex.new
      @cookie_string = nil
    end

    def all_routes
      get("routes/group", referer: "#{BASE_URL}/linhas")
    end

    def route_trips(route_id)
      get("routetrips/#{route_id}", referer: "#{BASE_URL}/linhas/#{route_id}")
    end

    def shape_stops(shape_id)
      get("shapestops/#{shape_id}")
    end

    def stop_times(shape_id)
      get("stoptimes/shape/#{shape_id}")
    end

    def trip_stop_times(trip_id)
      get("stoptimes/#{trip_id}")
    end

    def realtime_trips(route_id)
      get("stoptrips/-#{route_id}", referer: "#{BASE_URL}/linhas/#{route_id}")
    end

    private

    def default_http_client(open_timeout:, read_timeout:)
      Faraday.new(url: API_URL) do |f|
        f.options.open_timeout = open_timeout
        f.options.timeout = read_timeout
      end
    end

    def get(endpoint, referer: nil)
      response = perform_request(endpoint, referer:)

      if [ 401, 403 ].include?(response.status) && refresh_cookies!
        response = perform_request(endpoint, referer:)
      end

      unless response.success?
        raise UpstreamError, "Upstream returned HTTP #{response.status} for #{endpoint}"
      end

      JSON.parse(response.body)
    rescue Faraday::Error, JSON::ParserError => e
      raise UpstreamError, "Upstream request failed for #{endpoint}: #{e.message}"
    end

    def perform_request(endpoint, referer:)
      @http_client.get(endpoint) do |req|
        request_headers(referer:).each { |key, value| req.headers[key] = value }
      end
    end

    def request_headers(referer:)
      headers = {
        "accept" => "application/json, text/plain, */*",
        "user-agent" => @user_agent,
        "referer" => referer || BASE_URL
      }
      cookie = current_cookie_string
      headers["cookie"] = cookie if cookie.present?
      headers
    end

    def current_cookie_string
      @cookie_mutex.synchronize { @cookie_string }
    end

    def refresh_cookies!
      new_cookie = @cookie_refresher.call
      return false if new_cookie.blank?

      @cookie_mutex.synchronize { @cookie_string = new_cookie }
      true
    rescue StandardError => e
      Rails.logger.error("OnibusPulse::Client cookie refresh failed: #{e.class}: #{e.message}")
      false
    end

    def refresh_cookies_with_browser
      require "ferrum"

      browser_options = {
        headless: true,
        browser_options: {
          "no-sandbox" => nil,
          "disable-dev-shm-usage" => nil
        }
      }
      chromium_path = ENV.fetch("CHROMIUM_PATH", "/usr/bin/chromium")
      browser_options[:browser_path] = chromium_path if File.exist?(chromium_path)

      browser = Ferrum::Browser.new(**browser_options)
      browser.go_to(BASE_URL)
      sleep 5
      browser.cookies.all.values.map { |cookie| "#{cookie.name}=#{cookie.value}" }.join("; ")
    ensure
      browser&.quit
    end
  end
end
