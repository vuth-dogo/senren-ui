# frozen_string_literal: true

require_relative '../application_integration_test_case'
require 'nokogiri'

# Inspect every registered preview, including nested controls. A focus/hover
# animation is insufficient: the variant must read the real expansion state.
class ToggleIndicatorsPropertyTest < ApplicationIntegrationTestCase
  TRIGGERS = '[aria-expanded], [data-action*="#toggle"], [data-action*="#open"], ' \
             '[data-action*="#show"], select, input[type="date"]'

  def test_every_expansion_indicator_is_bound_to_its_trigger_state
    get '/components/kitchen_sink'
    assert_response :success

    doc = Nokogiri::HTML5(response.body)
    previews = doc.css('[data-preview-component]').map { |node| node['data-preview-component'] }
    assert_empty Senren::Rails::Registry.load!.names - previews, 'must audit every registered component'

    failures = doc.css(TRIGGERS).flat_map do |trigger|
      root = trigger.key?('data-senren-component') ? trigger : trigger.ancestors('[data-senren-component]').first
      next [] unless root

      component = root['data-senren-component']
      # Sidebar's hamburger is an action-only icon button (plan 029).
      # Theme switching and password reveal do not expand a panel.
      next [] if %w[sidebar theme_toggle api_key_field].include?(component)

      indicators = if trigger.name == 'select'
                     root.css('svg[aria-hidden="true"]')
                   else
                     trigger.css('svg[aria-hidden="true"], span[aria-hidden="true"]')
                   end
      indicators.reject { |icon| bound_to_trigger?(icon, trigger) }
                .map { |icon| "#{component}: indicator does not follow trigger state: #{icon.to_html}" }
    end

    assert_empty failures, failures.join("\n")
  end

  private

  def bound_to_trigger?(icon, trigger)
    classes = icon['class'].to_s.split
    return false unless classes.include?('transition-transform')

    if trigger.name == 'select'
      trigger['class'].to_s.split.include?('peer') && classes.include?('peer-[:open]:rotate-180')
    else
      trigger.key?('aria-expanded') && trigger['class'].to_s.split.include?('group') &&
        classes.include?('group-aria-expanded:rotate-180')
    end
  end
end
