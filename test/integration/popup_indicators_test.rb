# frozen_string_literal: true

require_relative '../application_integration_test_case'
require 'view_component/test_case'

class PopupIndicatorsTest < ViewComponent::TestCase
  COMPONENTS = [Senren::DropdownMenuComponent, Senren::PopoverComponent].freeze

  COMPONENTS.each do |klass|
    define_method("test_#{klass.name.demodulize.underscore}_default_text_slot_has_an_aria_bound_indicator") do
      doc = render_popup(klass)
      trigger = doc.at_css('[data-action*="#toggle"]')
      icon = trigger.at_css('[data-senren-indicator]')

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
      doc = render_popup(klass, button: true, caller_icon: true)
      trigger = doc.at_css('[data-action*="#toggle"]')

      refute_nil trigger.at_css('svg[aria-hidden="true"]'), "#{klass}: missing indicator for caller button (R-B1)"
      assert_equal 1, trigger.css('button').size
      button = trigger.at_css('button')
      assert_equal 'font-bold', button['class']
      assert_equal 'click->analytics#track', button['data-action']
      assert_equal 'Options', button.at_css('span').text
      assert_equal 1, button.css('svg[data-caller-icon]').size
      assert_nil button.at_css('[data-senren-indicator]'), 'SSR glyph starts in the wrapper'
      assert_equal 1, trigger.css('[data-senren-indicator]').size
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

  def test_panel_ids_are_stable_and_independent_of_trigger_markup
    COMPONENTS.each do |klass|
      text = render_popup(klass, id: 'stable-popup')
      button = render_popup(klass, id: 'stable-popup', button: true)
      assert_equal text.at_css('[hidden]')['id'], button.at_css('[hidden]')['id'],
                   "#{klass}: panel identity must not depend on trigger HTML"
      plain = render_popup(klass).at_css('[hidden]')['id']
      wrapped = render_popup(klass, button: true).at_css('[hidden]')['id']
      assert_equal plain, wrapped, "#{klass}: default ID uses the label, not trigger markup"
    end
  end

  def test_generated_panel_ids_are_bounded_even_for_long_root_ids
    COMPONENTS.each do |klass|
      panel = render_popup(klass, id: 'long-popup-' * 100).at_css('[hidden]')
      assert_operator panel['id'].length, :<=, 64, klass.name
    end
  end

  def test_caller_chevron_suppresses_generated_indicator_even_before_enhancement
    COMPONENTS.each do |klass|
      tags = ActionController::Base.helpers.tag
      doc = render_inline(klass.new) do |popup|
        popup.with_trigger do
          tags.button(type: 'button') do
            tags.svg(data: { senren_chevron: true }, aria: { hidden: true })
          end
        end
      end
      assert_equal 1, doc.css('[data-senren-chevron]').size, "#{klass}: must not duplicate caller chevron in SSR"
      assert_nil doc.at_css('[data-senren-indicator]'), 'no generated indicator beside a custom one'
    end
  end

  def test_decorative_svg_titles_do_not_change_default_panel_identity
    COMPONENTS.each do |klass|
      plain = render_popup(klass).at_css('[hidden]')['id']
      decorated = render_popup(klass, button: true, caller_icon: 'Arrow').at_css('[hidden]')['id']
      assert_equal plain, decorated, "#{klass}: decorative SVG text is not trigger identity"
    end
  end

  def test_explicit_root_identity_cannot_collide_with_a_default_label
    COMPONENTS.each do |klass|
      explicit = render_popup(klass, id: 'settings').at_css('[hidden]')['id']
      fallback = render_popup(klass, label: 'settings').at_css('[hidden]')['id']
      refute_equal explicit, fallback, "#{klass}: root IDs and labels need separate namespaces"
    end
  end

  def test_string_keyed_root_id_preserves_explicit_identity
    COMPONENTS.each do |klass|
      symbol_id = render_popup(klass, id: 'string-root').at_css('[hidden]')['id']
      string_id = render_popup(klass, **{ 'id' => 'string-root' }).at_css('[hidden]')['id']
      assert_equal symbol_id, string_id, klass.name
    end
  end

  def test_inert_template_chevron_does_not_suppress_visible_indicator
    COMPONENTS.each do |klass|
      tags = ActionController::Base.helpers.tag
      doc = render_inline(klass.new) do |popup|
        popup.with_trigger { tags.template(tags.svg(data: { senren_chevron: true })) + tags.button('Options') }
      end
      refute_nil doc.at_css('[data-senren-indicator]'), "#{klass}: template content is inert"
    end
  end

  private

  def render_popup(klass, button: false, caller_icon: false, label: 'Options', **options)
    tags = ActionController::Base.helpers.tag
    render_inline(klass.new(**options)) do |popup|
      popup.with_trigger do
        if button
          tags.button(type: 'button', class: 'font-bold', data: { action: 'click->analytics#track' }) do
            text = tags.span(label)
            title = caller_icon.is_a?(String) ? caller_icon : nil
            icon = tags.svg(tags.title(title), data: { caller_icon: true }, aria: { hidden: true })
            caller_icon ? text + icon : text
          end
        else
          label
        end
      end
    end
  end
end
