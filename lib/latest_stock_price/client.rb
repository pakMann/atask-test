require 'net/http'
require 'json'

module LatestStockPrice
  class Client
    BASE_URL = 'https://latest-stock-price.p.rapidapi.com'.freeze

    # to make this test quickly, i'll just put the API key here instead of using credentials.yml
    def initialize(api_key:'a14ce350b9msh4ea3436e2429beep11149ejsncdb3f204e06f')
      @api_key = api_key
    end

    def price_all
      get('/equities')
    end

    def prices(symbol)
      get("/equities-enhanced?Symbols=#{symbol}")
    end

    private

    def get(path)
      url = URI("#{BASE_URL}#{path}")
      http = Net::HTTP.new(url.host, url.port)
      http.use_ssl = true

      request = Net::HTTP::Get.new(url)
      request['X-RapidAPI-Key'] = @api_key
      request['X-RapidAPI-Host'] = 'latest-stock-price.p.rapidapi.com'

      response = http.request(request)

      raise "API Error: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    end
  end
end
