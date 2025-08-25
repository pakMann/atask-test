require 'rails_helper'
require 'latest_stock_price/client'

RSpec.describe LatestStockPrice::Client do
  let(:api_key) { 'test-key' }
  let(:client) { described_class.new(api_key: api_key) }

  let(:sample_data) do
    [
      {
        "Symbol" => "ITC.NS",
        "Date/Time" => "2025-08-25T09:19:02Z",
        "Total Volume" => "278287",
        "Net Change" => "-0.7",
        "LTP" => "397.6",
        "Name" => "ITC Ltd.",
        "%Chng" => "-0.18"
      },
      {
        "Symbol" => "TATADVRA.NS",
        "Date/Time" => "2024-08-29T15:59:21Z",
        "Total Volume" => "11092778",
        "Net Change" => "0",
        "LTP" => "768.65",
        "Name" => "Tata Motors Ltd. - DVR",
        "%Chng" => "0"
      }
    ]
  end

  before do
    stub_request(:get, %r{latest-stock-price\.p\.rapidapi\.com/equities$})
      .to_return(status: 200, body: sample_data.to_json, headers: { 'Content-Type' => 'application/json' })

    stub_request(:get, %r{latest-stock-price\.p\.rapidapi\.com/equities-enhanced\?Symbols=ITC.NS})
      .to_return(status: 200, body: [sample_data.first].to_json, headers: { 'Content-Type' => 'application/json' })

    stub_request(:get, %r{latest-stock-price\.p\.rapidapi\.com/equities-enhanced\?Symbols=ITC.NS,TATADVRA.NS})
      .to_return(status: 200, body: sample_data.to_json, headers: { 'Content-Type' => 'application/json' })
  end

  describe '#price_all' do
    it 'returns all equities data' do
      result = client.price_all
      expect(result.size).to eq(2)
      expect(result.first['Symbol']).to eq('ITC.NS')
      expect(result.last['Symbol']).to eq('TATADVRA.NS')
    end
  end

  describe '#prices' do
    it 'returns data for one symbol' do
      result = client.prices('ITC.NS')
      expect(result.first['Symbol']).to eq('ITC.NS')
      expect(result.first['LTP']).to eq('397.6')
    end

    it 'returns data for multiple symbols' do
      result = client.prices('ITC.NS,TATADVRA.NS')
      symbols = result.map { |r| r['Symbol'] }
      expect(symbols).to include('ITC.NS', 'TATADVRA.NS')
    end
  end

  describe 'error handling' do
    it 'raises error when API response is not success' do
      stub_request(:get, %r{latest-stock-price\.p\.rapidapi\.com/equities$})
        .to_return(status: 500, body: 'Internal Server Error')

      expect { client.price_all }.to raise_error('API Error: 500')
    end
  end
end
