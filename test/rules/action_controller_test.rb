# frozen_string_literal: true

class ActionControllerRulesTest < Minitest::Test
  CONTROLLER = "app/controllers/posts_controller.rb"

  def test_filter_to_action
    assert_fix "FilterToAction", "before_filter :login\nskip_around_filter :x, only: :show\n",
               "before_action :login\nskip_around_action :x, only: :show\n", path: CONTROLLER
  end

  def test_filter_with_receiver_is_ignored
    assert_no_offense "FilterToAction", "foo.before_filter :x\n", path: CONTROLLER
  end

  def test_skip_filter_is_reported_without_fix
    assert_no_fix "FilterToAction", "skip_filter :x\n", path: CONTROLLER
    assert_no_fix "FilterToAction", "skip_action_callback :x\n", path: CONTROLLER
  end

  def test_render_text_is_unsafe
    source = "render text: \"ok\", status: 200\n"
    assert_fix "RenderText", source, source, path: CONTROLLER
    assert_fix "RenderText", source, "render plain: \"ok\", status: 200\n", path: CONTROLLER, unsafe: true
  end

  def test_render_text_hash_rocket
    assert_fix "RenderText", "render :text => \"ok\"\n", "render :plain => \"ok\"\n", path: CONTROLLER, unsafe: true
  end

  def test_render_nothing
    assert_fix "RenderNothing", "render nothing: true\n", "head :ok\n", path: CONTROLLER
    assert_fix "RenderNothing", "render(nothing: true, status: 204)\n", "head 204\n", path: CONTROLLER
  end

  def test_render_nothing_with_other_options_is_not_fixed
    assert_no_fix "RenderNothing", "render nothing: true, layout: false\n", path: CONTROLLER
  end

  def test_redirect_to_back
    assert_fix "RedirectToBack", "redirect_to :back, alert: \"No\"\n",
               "redirect_back(fallback_location: root_path, alert: \"No\")\n", path: CONTROLLER, unsafe: true
  end

  def test_redirect_to_other_targets_is_ignored
    assert_no_offense "RedirectToBack", "redirect_to root_path\nredirect_to :index\n", path: CONTROLLER
  end

  def test_redirect_to_back_with_a_block_or_options_variable_is_reported_not_fixed
    assert_no_fix "RedirectToBack", "redirect_to(:back) { |url| url }\n", path: CONTROLLER
    assert_no_fix "RedirectToBack", "redirect_to :back, flash_options\n", path: CONTROLLER
  end

  def test_http_positional_arguments
    path = "test/controllers/posts_controller_test.rb"
    assert_fix "HttpPositionalArguments", "get :show, id: 1, format: :json\n",
               "get :show, params: { id: 1, format: :json }\n", path: path
    assert_fix "HttpPositionalArguments", "post :create, { a: 1 }, { user_id: 2 }\n",
               "post :create, params: { a: 1 }, session: { user_id: 2 }\n", path: path
    assert_fix "HttpPositionalArguments", "patch \"/posts/1\", { a: 1 }\n",
               "patch \"/posts/1\", params: { a: 1 }\n", path: "spec/requests/posts_spec.rb"
  end

  def test_http_positional_arguments_in_integration_tests_pass_headers
    get = "get \"/admin\", { page: 2 }, { \"HTTP_AUTHORIZATION\" => auth }\n"
    assert_fix "HttpPositionalArguments", get,
               "get \"/admin\", params: { page: 2 }, headers: { \"HTTP_AUTHORIZATION\" => auth }\n",
               path: "test/integration/admin_test.rb"
    assert_fix "HttpPositionalArguments", "get \"/admin\", nil, { \"HTTP_AUTHORIZATION\" => auth }\n",
               "get \"/admin\", headers: { \"HTTP_AUTHORIZATION\" => auth }\n", path: "test/integration/admin_test.rb"
    assert_fix "HttpPositionalArguments", "post posts_path, post: { title: \"x\" }\n",
               "post posts_path, params: { post: { title: \"x\" } }\n", path: "spec/requests/posts_spec.rb"
    in_class = "class AdminTest < ActionDispatch::IntegrationTest\n  def test_x\n    get admin_path, {}, { \"X\" => 1 }\n  end\nend\n"
    assert_fix "HttpPositionalArguments", in_class, in_class.sub("{}, { \"X\" => 1 }", "params: {}, headers: { \"X\" => 1 }"),
               path: "test/admin_test.rb"
    message = offenses_for("HttpPositionalArguments", get, path: "test/integration/admin_test.rb").first.message
    assert_equal "Positional request arguments were removed in Rails 5.1; use `params:` and `headers:`.", message
  end

  def test_http_positional_arguments_nil_params_in_functional_tests
    assert_fix "HttpPositionalArguments", "get :show, nil, { user_id: 1 }\n", "get :show, session: { user_id: 1 }\n",
               path: "test/controllers/posts_controller_test.rb"
    assert_no_offense "HttpPositionalArguments", "get :show, nil\n", path: "test/controllers/posts_controller_test.rb"
    assert_no_offense "HttpPositionalArguments", "get show_path, { id: 1 }\n", path: "test/controllers/posts_controller_test.rb"
  end

  def test_http_positional_arguments_path_string_marks_an_integration_test
    # A "/path" first argument means an integration test even outside test/integration.
    assert_fix "HttpPositionalArguments", "get \"/posts\", { page: 2 }, { \"X\" => 1 }\n",
               "get \"/posts\", params: { page: 2 }, headers: { \"X\" => 1 }\n",
               path: "test/controllers/posts_controller_test.rb"
  end

  def test_http_positional_arguments_several_calls_in_a_functional_test
    source = "get :show, { id: 1 }, { user_id: 2 }\nget :edit, { id: 1 }, { user_id: 2 }\n"
    assert_fix "HttpPositionalArguments", source, source.gsub("{ id: 1 }, {", "params: { id: 1 }, session: {"),
               path: "test/controllers/posts_controller_test.rb"
  end

  def test_http_new_style_is_ignored
    path = "test/controllers/posts_controller_test.rb"
    assert_no_offense "HttpPositionalArguments", "get :show, params: { id: 1 }\n", path: path
    assert_no_offense "HttpPositionalArguments", "get :index, format: :json\n", path: path
    assert_no_offense "HttpPositionalArguments", "get :index, xhr: true, params: { q: 1 }\n", path: path
  end

  def test_http_positional_arguments_only_in_tests
    assert_no_offense "HttpPositionalArguments", "get \"/posts\", to: \"posts#index\"\n", path: "config/routes.rb"
  end

  def test_respond_with
    offenses = offenses_for("RespondWith", "respond_to :html, :json\nrespond_with @post\n", path: CONTROLLER)
    assert_equal [1, 2], offenses.map(&:line)
  end

  def test_respond_with_skipped_outside_controllers_and_with_responders
    assert_no_offense "RespondWith", "it { expect(x).to respond_to(:name) }\n", path: "spec/models/x_spec.rb"
    source = "respond_to :html\nrespond_with @post\n"
    counts = [nil, "    responders (3.1.1)\n"].map do |locked|
      Dir.mktmpdir do |dir|
        File.write("#{dir}/Gemfile.lock", "GEM\n  specs:\n    rails (5.0.0)\n#{locked}")
        FileUtils.mkdir_p("#{dir}/app/controllers")
        runner("RespondWith", root: dir).process_source(source, path: "#{dir}/app/controllers/posts_controller.rb").offenses.size
      end
    end
    assert_equal [2, 0], counts
  end

  def test_respond_to_block_is_ignored
    assert_no_offense "RespondWith", "respond_to do |format|\n  format.html\nend\n", path: CONTROLLER
  end

  def test_render_text_keeps_string_key_style
    assert_fix "RenderText", "render \"text\" => \"ok\"\n", "render \"plain\" => \"ok\"\n", path: CONTROLLER, unsafe: true
    assert_fix "RenderText", "render \"text\": \"ok\"\n", "render \"plain\": \"ok\"\n", path: CONTROLLER, unsafe: true
  end

  def test_render_nothing_without_a_plain_true_is_reported_not_fixed
    assert_no_offense "RenderNothing", "render json: x\n", path: CONTROLLER
    assert_no_fix "RenderNothing", "render nothing: flag\n", path: CONTROLLER
    assert_no_fix "RenderNothing", "render(nothing: true) { x }\n", path: CONTROLLER
    assert_no_fix "RenderNothing", "render :show, nothing: true\n", path: CONTROLLER
    assert_no_fix "RenderNothing", "render nothing: true, **opts\n", path: CONTROLLER
  end

  def test_params_expect_leaves_what_it_cannot_rebuild
    assert_no_offense "ParamsExpect", "params.require(:a, :b).permit(:c)\n", path: CONTROLLER
    assert_no_offense "ParamsExpect", "params.require(key).permit(:c)\n", path: CONTROLLER
    ["params.require(:post).permit\n", "params.require(:post).permit(fields)\n",
     "params.require(:post).permit(:a) { x }\n", "params.require(:post).permit(**opts)\n",
     "params.require(:post).permit(key => [])\n", "params.require(:post).permit(tags: list)\n",
     "params.require(:post).permit(tags: [field])\n"].each do |source|
      assert_no_fix "ParamsExpect", source, path: CONTROLLER
    end
    assert_fix "ParamsExpect", "params.require(:post).permit({ meta: {} })\n",
               "params.expect(post: [{ meta: {} }])\n", path: CONTROLLER, unsafe: true
  end

  def test_fragment_cache_key
    source = "class PostsController < ApplicationController\n  fragment_cache_key \"v1\"\n  " \
             "fragment_cache_key { current_user.id }\n\n  def key\n    fragment_cache_key(\"posts\")\n  end\nend\n"
    expected = source.sub("fragment_cache_key(\"posts\")", "combined_fragment_cache_key(\"posts\")")
    assert_fix "FragmentCacheKey", source, expected, path: "app/controllers/posts_controller.rb", unsafe: true
    assert_equal 1, offenses_for("FragmentCacheKey", source, path: "app/controllers/posts_controller.rb").size
    assert_fix "FragmentCacheKey", "<%= controller.fragment_cache_key(@post) %>\n",
               "<%= controller.combined_fragment_cache_key(@post) %>\n", path: "app/views/posts/show.html.erb",
                                                                         unsafe: true
    assert_fix "FragmentCacheKey", "def k = fragment_cache_key(:a)\n", "def k = fragment_cache_key(:a)\n"
    # A class method body is still class level, where the macro is supported.
    assert_no_offense "FragmentCacheKey", "def self.setup\n  fragment_cache_key(\"v1\")\nend\n",
                      path: "app/controllers/posts_controller.rb"
  end

  def test_force_ssl
    path = "app/controllers/accounts_controller.rb"
    source = "class AccountsController < ApplicationController\n  force_ssl\nend\n"
    assert_equal 1, offenses_for("ForceSsl", source, path: path).size
    scoped = offenses_for("ForceSsl", "class A < B\n  force_ssl only: :edit\nend\n", path: path)
    assert_match(/does not carry over/, scoped.first.message)
    assert_no_offense "ForceSsl", "def force_ssl?\n  force_ssl\nend\nconfig.force_ssl = true\n", path: path
    assert_no_offense "ForceSsl", source, path: "config/application.rb"
  end

  def test_image_alt
    path = "app/views/posts/show.html.erb"
    offenses = offenses_for("ImageAlt", "<%= image_tag @src, alt: image_alt(@src) %>\n", path: path)
    assert_equal(%w[5.2 6.0], [offenses.first.deprecated_in, offenses.first.removed_in])
    assert_equal 1, offenses_for("ImageAlt", "helpers.image_alt(src)\n").size
    assert_no_offense "ImageAlt", "photo.image_alt(src)\nimage_alt\n"
  end

  def test_record_tag_helper
    Dir.mktmpdir do |dir|
      source = "<%= div_for(@post, class: \"x\") do %>\n<% end %>\n<%= content_tag_for(:li, @posts) do |p| %>\n<% end %>\n"
      assert_equal 2, offenses_for("RecordTagHelper", source, path: "#{dir}/app/views/a.html.erb", root: dir).size
      assert_no_offense "RecordTagHelper", "x.div_for(post)\ndiv_for\n", path: "#{dir}/app/helpers/a.rb", root: dir
    end
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile.lock", "GEM\n  specs:\n    record_tag_helper (1.0.1)\n")
      assert_no_offense "RecordTagHelper", "<%= div_for(@post) do %>\n<% end %>\n", path: "#{dir}/a.html.erb", root: dir
    end
  end

  def test_mailer_receive
    source = "class SupportMailer < ApplicationMailer\n  def receive(email)\n    Ticket.create!(body: email.body)\n  end\nend\n"
    offenses = offenses_for("Receive", source, path: "app/mailers/support_mailer.rb")
    assert_equal(%w[6.0 6.1], [offenses.first.deprecated_in, offenses.first.removed_in])
    assert_equal 1, offenses.size
    assert_equal 2, offenses_for("Receive", "SupportMailer.receive(STDIN.read)\nActionMailer::Base.receive(raw)\n",
                                 path: "script/mail.rb").size
    assert_no_offense "Receive", "class Socket\n  def receive(data) = data\nend\nqueue.receive(1)\nconn.receive(m)\n"
    assert_no_offense "Receive", "class SupportMailer < ApplicationMailer\n  def receive\n  end\nend\n",
                      path: "app/mailers/support_mailer.rb"
  end

  def test_render_file_view_path
    path = "app/controllers/posts_controller.rb"
    assert_fix "RenderFileViewPath", "render file: \"posts/show\"\nrender :file => \"shared/missing\", status: 404\n",
               "render template: \"posts/show\"\nrender :template => \"shared/missing\", status: 404\n", path: path, unsafe: true
    assert_no_fix "RenderFileViewPath", "render file: \"errors/404.html\"\n", path: path
    assert_no_offense "RenderFileViewPath",
                      "render file: \"public/404.html\"\nrender file: \"/srv/app/x.html\"\nrender file: Rails.root.join(\"x\")\n" \
                      "render template: \"posts/show\"\n", path: path
    assert_fix "RenderFileViewPath", "render({ file: \"posts/show\" })\n", "render({ template: \"posts/show\" })\n",
               path: path, unsafe: true
    assert_no_offense "RenderFileViewPath", "render :show\n", path: path
  end

  def test_layout_absolute_path
    path = "app/controllers/admin_controller.rb"
    source = "class AdminController < ApplicationController\n  layout \"/srv/app/views/admin\"\n\n  def show\n    " \
             "render :show, layout: Rails.root.join(\"app/views/layouts/print\").to_s\n  end\nend\n"
    offenses = offenses_for("LayoutAbsolutePath", source, path: path)
    assert_equal 2, offenses.size
    assert_equal(%w[6.0 6.1], [offenses.first.deprecated_in, offenses.first.removed_in])
    assert_no_offense "LayoutAbsolutePath", "layout \"admin\"\nlayout :pick\nrender layout: \"print\"\nlayout false\n",
                      path: path
    assert_equal 1, offenses_for("LayoutAbsolutePath", "layout \"/srv/\#{theme}/admin\"\n", path: path).size
    assert_no_offense "LayoutAbsolutePath", "layout \"\#{theme}/admin\"\nrender :show\n", path: path
  end

  def test_template_handler_arity
    path = "config/initializers/handlers.rb"
    assert_fix "TemplateHandlerArity",
               "ActionView::Template.register_template_handler :md, ->(template) { Md.render(template.source) }\n" \
               "ActionView::Template.register_template_handler(:x, lambda { |t| t.source })\n",
               "ActionView::Template.register_template_handler :md, ->(template, source) { Md.render(template.source) }\n" \
               "ActionView::Template.register_template_handler(:x, lambda { |t, source| t.source })\n", path: path, unsafe: true
    handler = "module MarkdownHandler\n  def self.call(template)\n    template.source.inspect\n  end\nend\n"
    assert_fix "TemplateHandlerArity", handler, handler.sub("call(template)", "call(template, source)"),
               path: "lib/markdown_handler.rb", unsafe: true
    assert_no_offense "TemplateHandlerArity", <<~RUBY, path: path
      ActionView::Template.register_template_handler :md, ->(template, source) { source }
      ActionView::Template.register_template_handler :y, ->(*args) { args }
      ActionView::Template.register_template_handler :z, MarkdownHandler
      ActionView::Template.register_template_handler :n, MarkdownHandler.new
      ActionView::Template.register_template_handler :e, -> { "" }
      ActionView::Template.register_template_handler :b, lambda { "" }
      ActionView::Template.register_template_handler :p, proc(&HANDLER)
      class Service
        def call(input) = input
      end
    RUBY
  end

  def test_view_base_construction
    cached = "ActionView::Base.with_empty_template_cache"
    assert_fix "ViewBaseConstruction",
               "view = ActionView::Base.new(ActionController::Base.view_paths, {}, self)\n" \
               "v = ActionView::Base.new(lookup_context)\nActionView::Base.new\n" \
               "ActionView::Base.with_view_paths(paths, assigns).render(template: \"x\")\n",
               "view = #{cached}.with_view_paths(ActionController::Base.view_paths, {}, self)\n" \
               "v = #{cached}.new(lookup_context, {}, nil)\n#{cached}.empty\n" \
               "#{cached}.with_view_paths(paths, assigns).render(template: \"x\")\n", path: "lib/pdf.rb"
    assert_no_fix "ViewBaseConstruction", "ActionView::Base.new(paths, {}, nil, [:pdf])\n", path: "lib/pdf.rb"
    assert_fix "ViewBaseConstruction",
               "ActionView::Base.new(lookup_context, assigns)\nActionView::Base.new(lookup_context, assigns, self)\n",
               "#{cached}.new(lookup_context, assigns, nil)\n#{cached}.new(lookup_context, assigns, self)\n",
               path: "lib/pdf.rb"
    assert_equal 1, offenses_for("ViewBaseConstruction", "class PdfView < ActionView::Base\nend\n",
                                 path: "lib/pdf_view.rb").size
    assert_equal 1, offenses_for("ViewBaseConstruction", "class PdfView < ActionView::Base\n  include Helpers\nend\n",
                                 path: "lib/pdf_view.rb").size
    assert_no_offense "ViewBaseConstruction", <<~RUBY, path: "lib/pdf_view.rb"
      class PdfView < ActionView::Base
        def compiled_method_container = self.class
      end
      #{cached}.new(lookup_context, {}, nil)
      OtherView.new
    RUBY
  end

  def test_action_view_removed_internals
    rule = "ActionView/RemovedInternals"
    source = <<~RUBY
      resolver.find_all_anywhere("show", "posts")
      lookup_context.find_file("posts/show")
      view_paths.find_file("x")
      format = lookup_context.rendered_format
      lookup_context.with_fallbacks { |c| c.find_template("x") }
      ActionView::FileSystemResolver.new("app/views", ":prefix/:action{.:formats,}")
      ActionView::Template.new(source, "id", handler, virtual_path: "x", updated_at: Time.now)
    RUBY
    offenses = offenses_for(rule, source, path: "lib/renderer.rb")
    assert_equal 7, offenses.size
    assert(offenses.all? { |o| o.removed_in == "6.1" })
    assert_no_offense rule, <<~RUBY, path: "lib/renderer.rb"
      Dir.find_file("x")
      lookup_context.with_fallbacks.find_template("x")
      ActionView::FileSystemResolver.new("app/views")
      ActionView::Template.new(source, "id", handler, locals: [])
      post.updated_at
      find_file("x")
      rendered_format
      new("app/views", ":prefix/:action")
      new("app/views")
    RUBY
    assert_equal 1, offenses_for(rule, "ActionView::Template.new\n", path: "lib/renderer.rb").size
  end
end
