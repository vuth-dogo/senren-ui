# frozen_string_literal: true

require_relative '../application_integration_test_case'
require 'view_component/test_case'
require 'nokogiri'

class ToggleIndicatorsRenderingTest < ViewComponent::TestCase
  def test_collapsible_closed_indicator_and_panel
    assert_collapsible_state(false)
  end

  def test_collapsible_initially_open_indicator_and_panel
    assert_collapsible_state(true)
  end

  def test_accordion_open_and_closed_indicators_use_their_own_trigger
    %w[first second].each do |open_id|
      render_inline(Senren::AccordionComponent.new(
                      items: [{ id: 'first', title: 'First' }, { id: 'second', title: 'Second' }], open: open_id
                    ))
      markup.css('button[aria-expanded]').each do |trigger|
        expanded = trigger['data-panel-id'] == open_id
        assert_equal expanded.to_s, trigger['aria-expanded']
        assert_aria_indicator(trigger)
        panel = markup.at_css("##{trigger['aria-controls']}")
        assert_equal !expanded, panel.key?('hidden')
      end
    end
  end

  def test_combobox_indicator_uses_aria_instead_of_a_second_icon_state
    render_inline(Senren::ComboboxComponent.new(name: 'status', options: [%w[one One]]))
    trigger = markup.at_css('button[aria-expanded]')

    assert_equal 'false', trigger['aria-expanded']
    assert_aria_indicator(trigger)
    assert markup.at_css('[data-senren--combobox-target="panel"]').key?('hidden')
  end

  def test_native_select_and_select_indicators_use_picker_open_state_instead_of_focus
    [Senren::NativeSelectComponent, Senren::SelectComponent].each do |klass|
      render_inline(klass.new(name: 'status', options: [%w[one One]]))
      select = markup.at_css('select')
      icon = markup.at_css('svg')

      assert_includes select['class'].split, 'peer', klass.name
      assert_includes icon['class'].split, 'peer-[:open]:rotate-180', klass.name
      refute_includes icon['class'], 'focus', klass.name
      assert_equal 'true', icon['aria-hidden']

      render_inline(klass.new(name: 'status', options: [%w[one One]], native_arrow: true))
      assert_nil markup.at_css('svg'), 'native arrow remains browser-owned'
    end
  end

  def test_native_select_and_select_use_platform_arrow_unless_open_selector_is_supported
    [Senren::NativeSelectComponent, Senren::SelectComponent].each do |klass|
      render_inline(klass.new(name: 'status', options: [%w[one One]]))
      select_classes = markup.at_css('select')['class'].split
      icon_classes = markup.at_css('svg')['class'].split

      assert_includes select_classes, 'appearance-auto', klass.name
      assert_includes select_classes, 'supports-[selector(:open)]:appearance-none', klass.name
      assert_includes select_classes, 'supports-[selector(:open)]:pr-9', klass.name
      refute_includes select_classes, 'appearance-none', klass.name
      refute_includes select_classes, 'pr-9', klass.name
      assert_includes icon_classes, 'hidden', klass.name
      assert_includes icon_classes, 'supports-[selector(:open)]:block', klass.name

      render_inline(klass.new(name: 'status', options: [%w[one One]], native_arrow: true))
      assert_includes markup.at_css('select')['class'].split, 'appearance-auto'
      refute_includes markup.at_css('select')['class'], 'supports-'
      assert_nil markup.at_css('svg')
    end
  end

  def test_sidebar_icon_button_swaps_distinct_glyphs_in_both_server_rendered_states
    { compact: false, default: true }.each do |variant, expanded|
      render_inline(Senren::SidebarComponent.new(variant: variant))
      trigger = markup.at_css('button')
      assert_equal expanded.to_s, trigger['aria-expanded']
      assert_includes trigger['class'].split, 'group', 'Sidebar toggle needs an ARIA state group (R-B2)'
      icons = trigger.css('svg[aria-hidden="true"]')
      assert_equal 2, icons.size, 'Sidebar needs distinct collapsed/expanded glyphs (R-B2)'
      collapsed, opened = icons
      icons.each { |icon| refute_nil icon.at_css('rect'), 'Sidebar glyph must depict a panel' }
      assert_equal(%w[panel-expand panel-collapse], icons.map { |icon| icon['data-senren-indicator'] })
      assert_equal 'm14 9 3 3-3 3', collapsed.at_css('path:last-child')['d']
      assert_equal 'm17 9-3 3 3 3', opened.at_css('path:last-child')['d']
      visible = icons.reject do |icon|
        classes = icon['class'].split
        expanded ? classes.include?('group-aria-expanded:hidden') : classes.include?('hidden')
      end
      assert_equal [expanded ? opened : collapsed], visible, 'exactly one glyph is visible in each SSR state'
      assert_includes collapsed['class'].split, 'group-aria-expanded:hidden'
      assert_includes opened['class'].split, 'hidden'
      assert_includes opened['class'].split, 'group-aria-expanded:block'
      refute_equal(
        collapsed.css('path').map { |path| path['d'] },
        opened.css('path').map { |path| path['d'] }
      )
    end
  end

  private

  def markup
    Nokogiri::HTML5.fragment(rendered_content)
  end

  def assert_collapsible_state(open)
    render_inline(Senren::CollapsibleComponent.new(open: open)) { 'Panel content' }
    trigger = markup.at_css('button')

    assert_equal open.to_s, trigger['aria-expanded']
    assert_equal !open, markup.at_css('[data-senren--collapsible-target="panel"]').key?('hidden')
    assert_aria_indicator(trigger)
    refute_includes trigger.text, '+'
  end

  def assert_aria_indicator(trigger)
    assert_includes trigger['class'].split, 'group'
    icon = trigger.at_css('svg[aria-hidden="true"]')
    refute_nil icon, 'expansion indicator must be a decorative SVG'
    assert_includes icon['class'].split, 'transition-transform'
    assert_includes icon['class'].split, 'group-aria-expanded:rotate-180'
  end
end
