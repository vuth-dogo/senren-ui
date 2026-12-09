# frozen_string_literal: true

require_relative '../application_integration_test_case'
require 'view_component/test_case'
require 'nokogiri'

# Inspect every registered preview, including nested controls. A focus/hover
# animation is insufficient: the variant must read the real expansion state.
class ToggleIndicatorsPropertyTest < ApplicationIntegrationTestCase
  include ViewComponent::TestHelpers

  # These previews MUST contain an indicator; discovering only existing icons
  # would silently pass if a template lost its indicator (plan 029 audit).
  REQUIRED_INDICATORS = %w[accordion collapsible combobox native_select select].freeze
  TRIGGERS = '[aria-expanded], [data-action*="#toggle"], [data-action*="#open"], ' \
             '[data-action*="#show"], select, input[type="date"]'

  def test_every_expansion_indicator_is_bound_to_its_trigger_state
    get '/components/kitchen_sink'
    assert_response :success

    doc = Nokogiri::HTML5(response.body)
    previews = doc.css('[data-preview-component]').map { |node| node['data-preview-component'] }
    assert_empty Senren::Rails::Registry.load!.names - previews, 'must audit every registered component'

    REQUIRED_INDICATORS.each do |component|
      preview = doc.at_css(%([data-preview-component="#{component}"]))
      refute_nil preview, "#{component}: missing preview"
      assert_required_indicators(preview, component)
    end

    failures = doc.css(TRIGGERS).flat_map do |trigger|
      root = trigger.key?('data-senren-component') ? trigger : trigger.ancestors('[data-senren-component]').first
      next [] unless root

      component = root['data-senren-component']
      # Sidebar's hamburger is an action-only icon button (plan 029).
      # Theme switching and password reveal do not expand a panel.
      next [] if %w[sidebar theme_toggle api_key_field].include?(component)

      indicators = indicators_for(trigger)
      indicators.reject { |icon| bound_to_trigger?(icon, trigger) }
                .map { |icon| "#{component}: indicator does not follow trigger state: #{icon.to_html}" }
    end

    assert_empty failures, failures.join("\n")
  end

  def test_required_indicators_remain_bound_in_both_server_rendered_states
    %w[accordion collapsible].each do |component|
      states = [false, true].map do |open|
        instance = if component == 'accordion'
                     Senren::AccordionComponent.new(items: [{ id: 'first', title: 'First' },
                                                            { id: 'second', title: 'Second' }],
                                                    open: open ? 'first' : 'second')
                   else
                     Senren::CollapsibleComponent.new(open: open)
                   end
        doc = render_inline(instance) { 'Panel' }
        assert_required_indicators(doc, component)
        expanded = doc.at_css('button')['aria-expanded']
        assert_equal open.to_s, expanded, component
        expanded
      end

      refute_equal states.first, states.last, "#{component}: open and closed ARIA must differ"
    end
  end

  private

  def indicators_for(trigger)
    if trigger.name == 'select'
      trigger.parent.css('svg[aria-hidden="true"]')
    else
      trigger.css('svg[aria-hidden="true"], span[aria-hidden="true"]')
    end
  end

  def assert_required_indicators(doc, component)
    triggers = doc.css(TRIGGERS)
    refute_empty triggers, "#{component}: missing expansion trigger"
    triggers.each do |trigger|
      indicators = indicators_for(trigger)
      refute_empty indicators, "#{component}: missing expansion indicator"
      indicators.each do |icon|
        assert bound_to_trigger?(icon, trigger), "#{component}: indicator does not follow trigger state"
      end
    end
  end

  def bound_to_trigger?(icon, trigger)
    classes = icon['class'].to_s.split
    return false unless classes.include?('transition-transform')

    if trigger.name == 'select'
      trigger['class'].to_s.split.include?('peer') && classes.include?('peer-[:open]:rotate-180') &&
        icon.previous_element == trigger
    else
      %w[true false].include?(trigger['aria-expanded']) && trigger['class'].to_s.split.include?('group') &&
        classes.include?('group-aria-expanded:rotate-180')
    end
  end
end
