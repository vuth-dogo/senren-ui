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
  REQUIRED_INDICATORS = %w[accordion collapsible combobox dropdown_menu popover sidebar native_select select].freeze
  TRIGGERS = '[aria-expanded], [data-action*="#toggle"], [data-action*="#open"], ' \
             '[data-action*="#show"], select, input[type="date"]'

  # User D1: scope is library-owned expansion controls. Each exemption is
  # named so future previews cannot silently widen the exception.
  EXEMPTIONS = {
    'context_menu' => 'Right-click surface has no library open/close trigger button.',
    'date_picker' => 'Native date input: the browser owns its picker and indicator.',
    'dialog' => 'Launcher opens a separate modal, not a collapsible region.',
    'alert_dialog' => 'Modal confirmation with cancel/confirm actions.',
    'sheet' => 'Modal drawer with a separate dismiss action, not a compacting sidebar.',
    'invite_member_dialog' => 'Separate invitation modal.',
    'hover_card' => 'Hover/focus preview, not a menu expansion control.',
    'tooltip' => 'Supplementary description using aria-describedby, not expansion.',
    'tabs' => 'Mutually selected panels use aria-selected, not expansion state.',
    'top_nav' => 'Links/caller actions; embedded popup components retain their own rule.',
    'command' => 'Inline, initially visible search/listbox; surrounding popups retain their own rule.',
    'theme_toggle' => 'Theme selection has no expandable panel.',
    'api_key_field' => 'Password visibility has no expandable panel.',
    'rich_text_editor_lite' => 'Formatting toggle/link prompt, not an expandable panel (Plan 029).'
  }.freeze
  # NativeSelect/Select: only the browser-owned arrow is exempt (native_arrow:
  # true or a platform fallback without :open support). Library custom arrows
  # remain required and are tested against the real native :open state.
  NATIVE_PICKER_EXEMPTIONS = %w[native_select select].freeze

  def test_decorative_caller_icons_are_not_expansion_indicators
    doc = Nokogiri::HTML5.fragment(<<~HTML)
      <button class="group" aria-expanded="false">
        <svg aria-hidden="true"><path d="M1 1h5" /></svg>
        <svg data-senren-indicator aria-hidden="true"
             class="transition-transform group-aria-expanded:rotate-180"></svg>
      </button>
    HTML
    assert_equal doc.css('[data-senren-indicator]'), indicators_for(doc.at_css('button'))
  end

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

    failures = indicator_failures(doc)

    assert_empty failures, failures.join("\n")
  end

  def test_required_indicators_remain_bound_in_both_server_rendered_states
    %w[accordion collapsible sidebar].each do |component|
      states = [false, true].map do |open|
        instance = if component == 'accordion'
                     Senren::AccordionComponent.new(items: [{ id: 'first', title: 'First' },
                                                            { id: 'second', title: 'Second' }],
                                                    open: open ? 'first' : 'second')
                   elsif component == 'sidebar'
                     Senren::SidebarComponent.new(variant: open ? :default : :compact)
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

  def test_newly_required_components_reject_missing_or_unbound_indicators
    get '/components/kitchen_sink'
    doc = Nokogiri::HTML5(response.body)

    %w[dropdown_menu popover sidebar].each do |component|
      original = doc.at_css(%([data-preview-component="#{component}"]))
      %i[icon aria group binding].each do |mutation|
        preview = original.dup
        trigger = preview.at_css('[aria-expanded]')
        case mutation
        when :icon then trigger.css('[data-senren-indicator]').remove
        when :aria then trigger.remove_attribute('aria-expanded')
        when :group then trigger['class'] = trigger['class'].split.reject { |value| value == 'group' }.join(' ')
        when :binding
          trigger.css('[data-senren-indicator]').each do |icon|
            icon['class'] = icon['class'].split.reject { |value| value.start_with?('group-aria-expanded:') }.join(' ')
          end
        end

        error = assert_raises(Minitest::Assertion, "#{component}: must reject missing #{mutation}") do
          assert_required_indicators(preview, component)
        end
        assert_match(/#{component}: (missing expansion indicator|indicator does not follow trigger state)/,
                     error.message)
      end
    end
  end

  def test_global_audit_rejects_new_expansion_controls_without_marked_indicators
    doc = Nokogiri::HTML5.fragment(<<~HTML)
      <div data-senren-component="future_popup">
        <button aria-expanded="false"><svg aria-hidden="true"></svg></button>
      </div>
    HTML
    assert_includes indicator_failures(doc), 'future_popup: missing expansion indicator'
  end

  def test_custom_native_select_is_not_exempt_when_its_indicator_is_removed
    doc = render_inline(Senren::NativeSelectComponent.new(name: 'status', options: [%w[one One]]))
    doc.css('[data-senren-indicator]').remove
    assert_includes indicator_failures(doc), 'native_select: missing expansion indicator'
  end

  def test_platform_native_select_is_exempt_by_ownership
    doc = render_inline(Senren::NativeSelectComponent.new(name: 'status', options: [], native_arrow: true))
    assert_empty indicator_failures(doc)
  end

  def test_top_nav_exemption_does_not_hide_a_nested_popup_missing_its_indicator
    doc = Nokogiri::HTML5.fragment(<<~HTML)
      <nav data-senren-component="top_nav">
        <div data-senren-component="popover"><button aria-expanded="false">Options</button></div>
      </nav>
    HTML
    assert_includes indicator_failures(doc), 'popover: missing expansion indicator'
  end

  private

  def indicator_failures(doc)
    doc.css(TRIGGERS).flat_map do |trigger|
      root = trigger.key?('data-senren-component') ? trigger : trigger.ancestors('[data-senren-component]').first
      next [] unless root

      component = root['data-senren-component']
      next [] if exempt_trigger?(component, trigger)

      indicators = indicators_for(trigger)
      next ["#{component}: missing expansion indicator"] if indicators.empty?

      indicators.reject { |icon| bound_to_trigger?(icon, trigger) }
                .map { |icon| "#{component}: indicator does not follow trigger state: #{icon.to_html}" }
    end
  end

  def exempt_trigger?(component, trigger)
    # A direct root select is native_arrow: true; custom-arrow mode has a
    # wrapper root. Determine ownership without looking for a missing marker.
    EXEMPTIONS.key?(component) ||
      (NATIVE_PICKER_EXEMPTIONS.include?(component) && trigger.name == 'select' &&
       trigger.key?('data-senren-component'))
  end

  def indicators_for(trigger)
    if trigger.name == 'select'
      trigger.parent.css('[data-senren-indicator]')
    else
      trigger.css('[data-senren-indicator]')
    end
  end

  def assert_required_indicators(doc, component)
    triggers = doc.css(TRIGGERS)
    refute_empty triggers, "#{component}: missing expansion trigger"
    triggers.each do |trigger|
      indicators = indicators_for(trigger)
      refute_empty indicators, "#{component}: missing expansion indicator"
      assert_sidebar_glyphs(indicators) if component == 'sidebar'
      indicators.each do |icon|
        assert bound_to_trigger?(icon, trigger), "#{component}: indicator does not follow trigger state"
      end
    end
  end

  def assert_sidebar_glyphs(indicators)
    assert_equal 2, indicators.size, 'sidebar: missing expansion indicator glyph pair'
    collapsed, expanded = indicators
    assert_includes collapsed['class'].split, 'group-aria-expanded:hidden',
                    'sidebar: indicator does not follow trigger state'
    assert_includes expanded['class'].split, 'hidden', 'sidebar: indicator does not follow trigger state'
    assert_includes expanded['class'].split, 'group-aria-expanded:block',
                    'sidebar: indicator does not follow trigger state'
    refute_equal collapsed.css('path').map { |path| path['d'] }, expanded.css('path').map { |path| path['d'] },
                 'sidebar: indicator does not follow trigger state; glyphs must differ'
  end

  def bound_to_trigger?(icon, trigger)
    classes = icon['class'].to_s.split
    if trigger.name == 'select'
      return trigger['class'].to_s.split.include?('peer') && classes.include?('peer-[:open]:rotate-180') &&
             classes.include?('transition-transform') && icon.previous_element == trigger
    end

    aria_group_bound?(trigger, icon) && state_variant?(classes)
  end

  def aria_group_bound?(trigger, icon)
    %w[true false].include?(trigger['aria-expanded']) && trigger['class'].to_s.split.include?('group') &&
      icon.ancestors.include?(trigger)
  end

  def state_variant?(classes)
    return true if classes.include?('group-aria-expanded:hidden')
    return classes.include?('hidden') if classes.include?('group-aria-expanded:block')

    classes.include?('transition-transform') && classes.include?('group-aria-expanded:rotate-180')
  end
end
