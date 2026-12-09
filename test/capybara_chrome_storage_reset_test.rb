# frozen_string_literal: true

require 'test_helper'
require 'open3'
require_relative 'support/capybara_chrome_storage_reset'

class CapybaraChromeStorageResetTest < Minitest::Test
  SUPPORT_FILE = File.expand_path('support/capybara_chrome_storage_reset.rb', __dir__)

  def setup
    @calls = []
    calls = @calls
    browser = Object.new
    browser.define_singleton_method(:execute_cdp) do |command, **params|
      calls << [command, params]
      :cdp_result
    end
    @driver = Class.new(Capybara::Driver::Base) do
      include Capybara::Selenium::Driver::ChromeDriver

      define_method(:browser) { browser }
    end.new
  end

  def test_wildcard_cookies_clear_browser_cookies_without_resolving_a_session
    with_capybara_value(:current_session, Object.new) do
      @driver.send(:execute_cdp, 'Storage.clearDataForOrigin', origin: '*', storageTypes: 'cookies')
    end

    assert_equal [['Network.clearBrowserCookies', {}]], @calls
  end

  def test_wildcard_local_storage_clears_server_and_app_host_origins
    with_origins('http://127.0.0.1:4567', 'https://example.test:8443/app?locale=vi#top') do
      @driver.send(:execute_cdp, 'Storage.clearDataForOrigin', origin: '*', storageTypes: 'cookies,local_storage')
    end

    assert_equal [
      ['Network.clearBrowserCookies', {}],
      ['Storage.clearDataForOrigin', { origin: 'http://127.0.0.1:4567', storageTypes: 'cookies,local_storage' }],
      ['Storage.clearDataForOrigin', { origin: 'https://example.test:8443', storageTypes: 'cookies,local_storage' }]
    ], @calls
  end

  def test_local_storage_deduplicates_the_server_and_app_host_origin
    with_origins('https://example.test:443', 'https://example.test/app') do
      @driver.send(:execute_cdp, 'Storage.clearDataForOrigin', origin: '*', storageTypes: 'local_storage')
    end

    assert_equal [
      ['Network.clearBrowserCookies', {}],
      ['Storage.clearDataForOrigin', { origin: 'https://example.test', storageTypes: 'local_storage' }]
    ], @calls
  end

  def test_local_storage_clears_only_the_owning_session_origins
    server = Struct.new(:base_url).new('http://127.0.0.1:9876')
    config = Struct.new(:app_host).new('https://owning.example.test/app')
    @driver.session = Struct.new(:server, :config).new(server, config)

    with_origins('http://127.0.0.1:4567', 'https://current.example.test/app') do
      @driver.send(:execute_cdp, 'Storage.clearDataForOrigin', origin: '*', storageTypes: 'local_storage')
    end

    assert_equal [
      ['Network.clearBrowserCookies', {}],
      ['Storage.clearDataForOrigin', { origin: 'http://127.0.0.1:9876', storageTypes: 'local_storage' }],
      ['Storage.clearDataForOrigin', { origin: 'https://owning.example.test', storageTypes: 'local_storage' }]
    ], @calls
  end

  def test_local_storage_strips_app_host_credentials_and_deduplicates_the_origin
    with_origins('https://example.test:8443', 'https://user:pass@example.test:8443/app?locale=vi#top') do
      @driver.send(:execute_cdp, 'Storage.clearDataForOrigin', origin: '*', storageTypes: 'local_storage')
    end

    assert_equal [
      ['Network.clearBrowserCookies', {}],
      ['Storage.clearDataForOrigin', { origin: 'https://example.test:8443', storageTypes: 'local_storage' }]
    ], @calls
  end

  def test_local_storage_uses_app_host_without_a_local_server
    with_origins(nil, 'https://[::1]:8443/app') do
      @driver.send(:execute_cdp, 'Storage.clearDataForOrigin', origin: '*', storageTypes: 'local_storage')
    end

    assert_equal [
      ['Network.clearBrowserCookies', {}],
      ['Storage.clearDataForOrigin', { origin: 'https://[::1]:8443', storageTypes: 'local_storage' }]
    ], @calls
  end

  def test_local_storage_without_any_origin_still_clears_cookies
    with_origins(nil, nil) do
      @driver.send(:execute_cdp, 'Storage.clearDataForOrigin', origin: '*', storageTypes: 'local_storage')
    end

    assert_equal [['Network.clearBrowserCookies', {}]], @calls
  end

  def test_other_commands_and_concrete_origins_pass_through_with_their_return_value
    calls = [
      ['Network.clearBrowserCookies', {}],
      ['Network.setCacheDisabled', { cacheDisabled: true, origin: '*' }],
      ['Storage.clearDataForOrigin', { origin: 'https://example.test', storageTypes: 'cookies,local_storage' }]
    ]

    calls.each do |command, params|
      assert_equal :cdp_result, @driver.send(:execute_cdp, command, params)
    end
    assert_equal calls, @calls
  end

  def test_version_guard_patches_only_capybara_up_to_3_40_0_without_output
    script = <<~RUBY
      require 'capybara'
      Capybara.send(:remove_const, :VERSION)
      Capybara.const_set(:VERSION, ARGV.fetch(0))
      require ARGV.fetch(1)
      patched = Capybara::Selenium::Driver::ChromeDriver.ancestors.any? do |ancestor|
        ancestor.name == 'CapybaraChromeStorageReset'
      end
      abort 'Unexpected version guard result' unless patched == (ARGV.fetch(2) == 'true')
    RUBY

    { '3.39.2' => true, '3.40.0' => true, '3.40.1' => false, '3.41.0' => false }.each do |version, patched|
      stdout, stderr, status = Open3.capture3(RbConfig.ruby, '-e', script, version, SUPPORT_FILE, patched.to_s)

      assert status.success?, "Capybara #{version}: #{stderr}"
      assert_empty stdout
      assert_empty stderr
    end
  end

  private

  def with_origins(server_url, app_host, &block)
    server = server_url && Struct.new(:base_url).new(server_url)
    session = Struct.new(:server).new(server)
    config = Struct.new(:app_host).new(app_host)
    with_capybara_value(:current_session, session) do
      with_capybara_value(:app_host, app_host) do
        with_capybara_value(:session_options, config, &block)
      end
    end
  end

  def with_capybara_value(name, value)
    original = Capybara.method(name)
    Capybara.define_singleton_method(name) { value }
    yield
  ensure
    Capybara.define_singleton_method(name, original)
  end
end
