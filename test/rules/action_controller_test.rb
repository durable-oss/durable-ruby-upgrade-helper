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
end
