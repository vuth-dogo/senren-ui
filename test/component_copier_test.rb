# frozen_string_literal: true

require 'test_helper'
require 'senren/rails'
require 'senren/rails/component_copier'
require 'senren/rails/host_paths'
require 'senren/rails/registry'

module Senren
  module Rails
    class ComponentCopierTest < Minitest::Test
      def setup
        @root = Dir.mktmpdir
        @paths = HostPaths.new(@root)
        @stdout = StringIO.new
      end

      def teardown
        FileUtils.remove_entry(@root) if @root && Dir.exist?(@root)
      end

      def test_missing_template_aborts_before_installed_ledger_is_written
        copier = ComponentCopier.new(registry: ghost_registry, paths: @paths, stdout: @stdout)

        assert_raises(ComponentCopier::MissingTemplate) do
          copier.install(['ghost'])
        end

        refute @paths.installed_components.exist?
      end

      %w[dropdown_menu popover].each do |name|
        define_method("test_#{name}_without_client_omits_both_popup_modules") do
          copier = ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout)
          copier.install([name], client_override: false)

          refute_path_exists @paths.stimulus_dir.join("#{name}_controller.js")
          refute_path_exists @paths.stimulus_dir.join('popup_controller.js')
        end

        define_method("test_#{name}_installs_and_refreshes_its_shared_popup_module") do
          copier = ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout)
          copier.install([name])
          helper = @paths.stimulus_dir.join('popup_controller.js')

          assert_path_exists helper
          source = File.read(File.expand_path('../templates/controllers/popup_controller.js', __dir__))
          assert_equal source, helper.read
          assert_includes @paths.stimulus_dir.join("#{name}_controller.js").read,
                          '"controllers/senren/popup_controller"'

          helper.write('// local customization')
          copier.install([name])
          assert_equal '// local customization', helper.read
          copier.install([name], force: true)
          assert_equal source, helper.read
        end
      end

      def test_indicator_refresh_preserves_local_edits_unless_forced_and_recopies_all_files
        names = %w[collapsible combobox native_select select]
        registry = Registry.load!
        copier = ComponentCopier.new(registry: registry, paths: @paths, stdout: @stdout)
        copier.install(names)
        originals = names.flat_map { |name| registry.fetch(name).files }.uniq.to_h do |relative|
          path = File.join(@root, relative)
          [path, File.read(path)]
        end
        originals.each_key { |path| File.write(path, '# local customization') }

        copier.install(names)
        originals.each_key do |path|
          assert_equal '# local customization', File.read(path), "must skip existing file: #{path}"
        end

        copier.install(names, force: true)
        originals.each do |path, source|
          assert_equal source, File.read(path), "--force must refresh: #{path}"
        end
      end

      def test_install_migrates_existing_base_component_for_url_helpers
        @paths.ensure_dirs!
        File.write(@paths.base_component_path, <<~RUBY)
          module Senren
            class BaseComponent < ViewComponent::Base
            end
          end
        RUBY

        copier = ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout)
        copier.install(['link'])

        base_component = @paths.base_component_path.read

        assert_includes base_component, 'def safe_url'
        assert_includes base_component, 'def safe_media_url'
        assert_includes base_component, 'return url unless uri.scheme'
        assert_includes @stdout.string, 'url helpers'
        assert @paths.components_dir.join('link_component.html.erb').exist?
      end

      # A component copied by `senren:add` calls senren_t. A host whose
      # BaseComponent was written before that existed would raise NoMethodError
      # the first time the component rendered.
      def test_install_adds_senren_t_to_an_older_base_component
        @paths.ensure_dirs!
        File.write(@paths.base_component_path, <<~RUBY)
          module Senren
            class BaseComponent < ViewComponent::Base
              def safe_url(value) = value
              def safe_media_url(value) = value
            end
          end
        RUBY

        ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout).install(['pagination'])

        base_component = @paths.base_component_path.read

        assert_includes base_component, 'def senren_t(key, default:, **options)'
        assert_includes base_component, "I18n.t(\"senren.\#{key}\""
        assert_includes @stdout.string, 'senren_t'
      end

      def test_a_fresh_install_has_senren_t_exactly_once
        copier = ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout)
        copier.install(['pagination'])
        copier.install(['badge'])

        assert_equal 1, @paths.base_component_path.read.scan('def senren_t').size
      end

      def test_the_translation_helper_is_not_appended_through_a_link_that_leaves_the_app_root
        outside = Pathname.new(Dir.mktmpdir)
        victim = outside.join('victim.rb')
        victim.write("# outside the app root\n")
        @paths.ensure_dirs!
        File.symlink(victim.to_s, @paths.base_component_path.to_s)

        ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout)
                       .send(:ensure_base_component_translation_helper!)

        assert_equal "# outside the app root\n", victim.read
      ensure
        FileUtils.remove_entry(outside) if outside && Dir.exist?(outside)
      end

      # 'ghost' is can_have_client but lists no controller file, so --client
      # cannot install anything. Silently recording client: true in the ledger
      # would misinform both developers and the AI agents that read it.
      def test_client_override_without_a_controller_is_rejected
        copier = ComponentCopier.new(registry: ghost_registry, paths: @paths, stdout: @stdout)

        error = assert_raises(ArgumentError) do
          copier.install(['ghost'], client_override: true)
        end

        assert_includes error.message, 'ghost'
        assert_includes error.message, '--client'
        refute @paths.installed_components.exist?, 'no ledger entry may be written for a rejected install'
      end

      def test_client_override_only_validates_explicitly_requested_components
        copier = ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout)

        # dialog ships a controller; whatever it pulls in as a dependency must
        # not fail the install just because it has none.
        copier.install(['dialog'], client_override: true)

        entry = YAML.safe_load_file(@paths.installed_components)['installed'].find { |e| e['name'] == 'dialog' }

        assert entry['client'], 'dialog installs a controller, so the ledger should record client: true'
        assert @paths.stimulus_dir.join('dialog_controller.js').exist?
      end

      def test_ledger_never_records_client_for_a_component_without_a_controller
        copier = ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout)
        copier.install(['button'])

        entry = YAML.safe_load_file(@paths.installed_components)['installed'].find { |e| e['name'] == 'button' }

        refute entry['client'], 'button has no controller file, so the ledger must not claim client behavior'
      end

      # Regression: the base-component migration appends with File.open(_, 'a')
      # rather than going through copy_file, so it bypassed both the symlink
      # refusal and the containment check. Path expansion does not resolve
      # symlinks, so the write landed on the link's target — outside the app
      # root that containment exists to enforce.
      def test_url_helper_migration_refuses_to_append_through_a_symlink
        outside = Pathname.new(Dir.mktmpdir)
        victim = outside.join('victim.rb')
        victim.write("# outside the app root\n")

        @paths.ensure_dirs!
        @paths.base_component_path.parent.mkpath
        File.symlink(victim.to_s, @paths.base_component_path.to_s)

        copier = ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout)
        copier.send(:ensure_base_component_url_helpers!)

        assert_equal "# outside the app root\n", victim.read,
                     'nothing may be written through the symlink'
        # Asserted on the outcome and on the path named, not on the word
        # "symlink": the policy is containment, and a link that stays inside the
        # repo is legitimate, so the message now reports where the write would
        # have landed rather than that a link exists.
        assert_includes @stdout.string, 'skip'
        assert_includes @stdout.string, victim.to_s
      ensure
        FileUtils.remove_entry(outside) if outside && Dir.exist?(outside)
      end

      def test_copy_refuses_to_write_outside_the_app_root
        copier = ComponentCopier.new(registry: Registry.load!, paths: @paths, stdout: @stdout)
        escape = Pathname.new(@root).join('..', 'escaped_component.rb')

        error = assert_raises(ArgumentError) do
          copier.send(:assert_inside_host_root!, escape, 'escape::test')
        end

        assert_includes error.message, 'Refusing to write outside the app root'
      end

      private

      def ghost_registry
        Registry.new(
          {
            'components' => {
              'ghost' => {
                'category' => 'actions',
                'client' => false,
                'can_have_client' => true,
                'files' => [
                  'app/components/senren/ghost_component.rb',
                  'app/components/senren/ghost_component.html.erb'
                ],
                'depends_on' => [],
                'pairs_with' => [],
                'variants' => [],
                'accessibility' => [],
                'ai' => { 'use_for' => [], 'avoid' => [] }
              }
            }
          },
          { 'groups' => [] },
          { 'recipes' => {} }
        )
      end
    end
  end
end
