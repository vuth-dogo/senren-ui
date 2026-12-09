# frozen_string_literal: true

require_relative '../application_integration_test_case'
require 'view_component/test_case'

class PopupIndicatorsTest < ViewComponent::TestCase
  COMPONENTS = [Senren::DropdownMenuComponent, Senren::PopoverComponent].freeze

  COMPONENTS.each do |klass|
    define_method("test_#{klass.name.demodulize.underscore}_default_text_slot_has_an_aria_bound_indicator") do
      doc = render_popup(klass)
      trigger = doc.at_css('[data-action*="#toggle"]')
      icon = trigger.at_css('svg[aria-hidden="true"]')

      refute_nil icon, "#{klass}: missing default expansion indicator (R-B1)"
      assert_includes trigger['class'].split, 'group'
      assert_equal 'false', trigger['aria-expanded']
      assert_includes icon['class'].split, 'group-aria-expanded:rotate-180'
      assert_includes icon['class'].split, 'transition-transform'
      assert_includes trigger.text, 'Options'
    end
  end

  def test_caller_button_is_preserved_alongside_the_indicator_for_dom_enhancement
    COMPONENTS.each do |klass|
      doc = render_popup(klass, button: true)
      trigger = doc.at_css('[data-action*="#toggle"]')

      refute_nil trigger.at_css('svg[aria-hidden="true"]'), "#{klass}: missing indicator for caller button (R-B1)"
      assert_equal 1, trigger.css('button').size
      button = trigger.at_css('button')
      assert_equal 'font-bold', button['class']
      assert_equal 'click->analytics#track', button['data-action']
      assert_equal 'Options', button.at_css('span').text
    end
  end

  def test_indicator_false_removes_only_the_library_indicator
    COMPONENTS.each do |klass|
      doc = render_popup(klass, button: true, indicator: false)

      assert_nil doc.at_css('[data-senren-chevron]')
      assert_nil doc.at_css('svg[aria-hidden="true"]')
      assert_nil doc.at_css('[data-senren-component]')['indicator'], 'option must not leak into HTML'
      assert_equal 'Options', doc.at_css('button').text
    end
  end

  def test_panel_relationship_is_stable_and_can_be_disambiguated_with_root_id
    COMPONENTS.each do |klass|
      first = render_popup(klass, id: 'first')
      second = render_popup(klass, id: 'second')
      repeated = render_popup(klass, id: 'first')
      first_id = first.at_css('[hidden]')['id']

      refute_nil first_id, "#{klass}: popup needs an aria-controls destination"
      assert_equal first_id, first.at_css('[aria-expanded]')['aria-controls']
      assert_equal first_id, repeated.at_css('[hidden]')['id']
      refute_equal first_id, second.at_css('[hidden]')['id']
    end
  end

  private

  def render_popup(klass, button: false, **options)
    tags = ActionController::Base.helpers.tag
    render_inline(klass.new(**options)) do |popup|
      popup.with_trigger do
        if button
          tags.button(type: 'button', class: 'font-bold', data: { action: 'click->analytics#track' }) do
            tags.span('Options')
          end
        else
          'Options'
        end
      end
    end
  end
end
